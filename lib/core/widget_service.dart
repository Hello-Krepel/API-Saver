import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:home_widget/home_widget.dart';
import '../models/usage_log.dart';
import '../models/vault.dart';
import '../providers/vault_provider.dart';
import 'clipboard_service.dart';

class WidgetService {
  static final WidgetService _instance = WidgetService._internal();
  factory WidgetService() => _instance;
  WidgetService._internal();

  static const String appGroupId = 'group.com.apikeymanager.api_key_manager';
  static const String androidWidgetName = 'ApiKeyWidgetProvider';

  StreamSubscription<Uri?>? _widgetClickSubscription;
  String? _pendingCopyKeyId;

  /// Initialize HomeWidget and register click listener
  Future<void> initialize(BuildContext context, VaultProvider vaultProvider) async {
    if (kIsWeb || (!Platform.isAndroid && !Platform.isIOS)) {
      return;
    }

    try {
      await HomeWidget.setAppGroupId(appGroupId);

      // Handle click if app was launched directly from widget
      final initialUri = await HomeWidget.initiallyLaunchedFromHomeWidget();
      if (context.mounted && initialUri != null) {
        _handleWidgetUri(initialUri, context, vaultProvider);
      }

      // Listen to widget clicks when app is in foreground / background
      _widgetClickSubscription?.cancel();
      _widgetClickSubscription = HomeWidget.widgetClicked.listen((Uri? uri) {
        if (context.mounted && uri != null) {
          _handleWidgetUri(uri, context, vaultProvider);
        }
      });
    } catch (e) {
      debugPrint("WidgetService initialization error: $e");
    }
  }

  /// Process click URI from widget (e.g. apikeysaver://copy?id=123)
  void _handleWidgetUri(Uri uri, BuildContext context, VaultProvider vaultProvider) {
    final keyId = uri.queryParameters['id'];
    if (keyId == null || keyId.isEmpty) return;

    if (vaultProvider.isUnlocked && vaultProvider.vault != null) {
      _executeCopy(keyId, context, vaultProvider);
    } else {
      // Vault is locked, store pending key and notify user to unlock
      _pendingCopyKeyId = keyId;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unlock vault to copy the selected key'),
          duration: Duration(seconds: 3),
        ),
      );
    }
  }

  /// Execute the copy operation once vault is unlocked
  void checkPendingCopy(BuildContext context, VaultProvider vaultProvider) {
    if (_pendingCopyKeyId != null && vaultProvider.isUnlocked && vaultProvider.vault != null) {
      final keyId = _pendingCopyKeyId!;
      _pendingCopyKeyId = null;
      _executeCopy(keyId, context, vaultProvider);
    }
  }

  void _executeCopy(String keyId, BuildContext context, VaultProvider vaultProvider) {
    final vault = vaultProvider.vault;
    if (vault == null) return;

    final keyIndex = vault.keys.indexWhere((k) => k.id == keyId);
    if (keyIndex == -1) return;

    final key = vault.keys[keyIndex];
    ClipboardService.copyToClipboard(key.keyValue);

    key.addUsageLog(UsageLog(
      timestamp: DateTime.now(),
      action: 'copied',
      details: 'Copied from Home Screen Widget',
    ));
    vaultProvider.updateKey(key);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Copied "${key.name}" to clipboard!'),
        backgroundColor: Colors.deepPurple,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  /// Update widget data based on current vault state
  Future<void> updateWidget({required Vault? vault, required bool isUnlocked}) async {
    if (kIsWeb || (!Platform.isAndroid && !Platform.isIOS)) {
      return;
    }

    try {
      if (!isUnlocked || vault == null) {
        await HomeWidget.saveWidgetData<bool>('is_locked', true);
        await HomeWidget.saveWidgetData<String>('status_text', 'Vault Locked');
        await HomeWidget.saveWidgetData<int>('key_count', 0);
      } else {
        // Find favorites, or fallback to first 3 keys
        var displayKeys = vault.keys.where((k) => k.isFavorite).toList();
        if (displayKeys.isEmpty && vault.keys.isNotEmpty) {
          displayKeys = vault.keys.take(3).toList();
        }

        await HomeWidget.saveWidgetData<bool>('is_locked', false);
        await HomeWidget.saveWidgetData<String>(
          'status_text',
          displayKeys.isEmpty ? 'No Keys Available' : '${displayKeys.length} Quick Access Keys',
        );
        await HomeWidget.saveWidgetData<int>('key_count', min(displayKeys.length, 3));

        for (int i = 0; i < min(displayKeys.length, 3); i++) {
          final key = displayKeys[i];
          await HomeWidget.saveWidgetData<String>('key_${i}_id', key.id);
          await HomeWidget.saveWidgetData<String>('key_${i}_name', key.name);
          await HomeWidget.saveWidgetData<String>('key_${i}_service', key.service);
          await HomeWidget.saveWidgetData<String>('key_${i}_env', key.environment.toUpperCase());
          
          final raw = key.keyValue;
          final masked = raw.length > 8
              ? '${raw.substring(0, 4)}••••${raw.substring(raw.length - 4)}'
              : '••••••••';
          await HomeWidget.saveWidgetData<String>('key_${i}_masked', masked);
        }
      }

      await HomeWidget.updateWidget(
        name: androidWidgetName,
        androidName: androidWidgetName,
      );
    } catch (e) {
      debugPrint("Failed to update home widget: $e");
    }
  }

  void dispose() {
    _widgetClickSubscription?.cancel();
  }
}
