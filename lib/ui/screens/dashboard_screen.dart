import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:desktop_drop/desktop_drop.dart';
import 'package:receive_sharing_intent/receive_sharing_intent.dart';

import '../../core/clipboard_service.dart';
import '../../core/clipboard_scanner.dart';
import '../../core/env_parser.dart';
import '../../models/api_key.dart';
import '../../models/usage_log.dart';
import '../../providers/settings_provider.dart';
import '../../providers/vault_provider.dart';

import '../widgets/add_key_dialog.dart';
import '../widgets/export_vault_dialog.dart';
import '../widgets/import_vault_dialog.dart';
import '../widgets/import_confirmation_dialog.dart';
import '../widgets/dashboard/vault_drawer.dart';
import '../widgets/dashboard/key_card.dart';
import '../widgets/dashboard/expiration_banner.dart';
import '../widgets/dashboard/dashboard_settings_dialog.dart';
import '../widgets/dashboard/biometrics_dialog.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> with WidgetsBindingObserver {
  final TextEditingController _searchController = TextEditingController();
  final Set<String> _revealedKeys = {};
  String _searchQuery = '';
  bool _filterExpiringOnly = false;
  bool _filterFavoritesOnly = false;
  bool _hasCheckedExpiry = false;
  bool _bannerDismissed = false;
  String? _selectedFolderId;
  String? _selectedTag;
  bool _isDragging = false;

  StreamSubscription? _intentStreamSubscription;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkExpirations();
    });

    // Listen to media sharing incoming intents on mobile (Android/iOS)
    if (!kIsWeb && (Platform.isAndroid || Platform.isIOS)) {
      _intentStreamSubscription = ReceiveSharingIntent.instance.getMediaStream().listen((List<SharedMediaFile> value) {
        if (value.isNotEmpty && value.first.type == SharedMediaType.text) {
          _handleSharedText(value.first.path);
        }
      });

      // Handle intent when app is initially launched from closed state
      ReceiveSharingIntent.instance.getInitialMedia().then((List<SharedMediaFile> value) {
        if (value.isNotEmpty && value.first.type == SharedMediaType.text) {
          _handleSharedText(value.first.path);
          ReceiveSharingIntent.instance.reset();
        }
      });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _intentStreamSubscription?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkClipboardForKey();
    }
  }

  Future<void> _checkClipboardForKey() async {
    final provider = context.read<VaultProvider>();
    if (provider.vault == null) return;

    final detectedKey = await ClipboardScanner.scanClipboard();
    if (detectedKey != null && mounted) {
      final existingKey = provider.vault?.keys.any((k) => k.keyValue == detectedKey) ?? false;
      if (!existingKey) {
        _showClipboardPrompt(detectedKey);
      }
    }
  }

  void _showClipboardPrompt(String key) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF2A2A35),
        title: const Text('API Key Detected'),
        content: const Text(
          'We found an API key in your clipboard. Would you like to add it to your vault?',
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Ignore', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.tealAccent, foregroundColor: Colors.black),
            onPressed: () {
              Navigator.of(ctx).pop();
              showDialog(
                context: context,
                builder: (_) => AddKeyDialog(
                  initialKeyValue: key,
                  initialFolderId: _selectedFolderId,
                ),
              );
            },
            child: const Text('Add Key'),
          ),
        ],
      ),
    );
  }

  void _handleSharedText(String text) {
    showDialog(
      context: context,
      builder: (ctx) => AddKeyDialog(
        initialKeyValue: text,
        initialFolderId: _selectedFolderId,
      ),
    );
  }

  void _checkExpirations() {
    if (_hasCheckedExpiry || !mounted) return;
    final provider = context.read<VaultProvider>();
    final keys = provider.vault?.keys ?? [];
    final expiredKeys = keys.where((k) => k.isExpired).toList();
    final expiringSoonKeys = keys.where((k) => k.isExpiringSoon).toList();

    if (expiredKeys.isNotEmpty || expiringSoonKeys.isNotEmpty) {
      _hasCheckedExpiry = true;
      _showExpirationAlertModal(context, expiredKeys, expiringSoonKeys);
    }
  }

  void _showExpirationAlertModal(BuildContext context, List<dynamic> expiredKeys, List<dynamic> expiringSoonKeys) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: Colors.amberAccent, size: 28),
              SizedBox(width: 10),
              Expanded(child: Text('Key Expiration Alert', style: TextStyle(fontWeight: FontWeight.bold))),
            ],
          ),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'The following API keys in your vault have expired or will expire shortly. Review or rotate them to ensure continuous operation:',
                    style: TextStyle(fontSize: 13, color: Colors.white70),
                  ),
                  const SizedBox(height: 16),
                  if (expiredKeys.isNotEmpty) ...[
                    Row(
                      children: [
                        const Icon(Icons.error_outline, size: 16, color: Colors.redAccent),
                        const SizedBox(width: 6),
                        Text(
                          'Expired (${expiredKeys.length})',
                          style: const TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold, fontSize: 13),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ...expiredKeys.map((k) => Container(
                          margin: const EdgeInsets.only(bottom: 6),
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                          decoration: BoxDecoration(
                            color: Colors.redAccent.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.redAccent.withValues(alpha: 0.3)),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(k.name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                              Text(k.expirationLabel, style: const TextStyle(color: Colors.redAccent, fontSize: 11)),
                            ],
                          ),
                        )),
                    const SizedBox(height: 12),
                  ],
                  if (expiringSoonKeys.isNotEmpty) ...[
                    Row(
                      children: [
                        const Icon(Icons.timer_outlined, size: 16, color: Colors.amberAccent),
                        const SizedBox(width: 6),
                        Text(
                          'Expiring Soon (${expiringSoonKeys.length})',
                          style: const TextStyle(color: Colors.amberAccent, fontWeight: FontWeight.bold, fontSize: 13),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ...expiringSoonKeys.map((k) => Container(
                          margin: const EdgeInsets.only(bottom: 6),
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                          decoration: BoxDecoration(
                            color: Colors.amberAccent.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.amberAccent.withValues(alpha: 0.3)),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(k.name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                              Text(k.expirationLabel, style: const TextStyle(color: Colors.amberAccent, fontSize: 11)),
                            ],
                          ),
                        )),
                  ],
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Dismiss'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.amber.shade800),
              onPressed: () {
                Navigator.of(dialogContext).pop();
                setState(() => _filterExpiringOnly = true);
              },
              child: const Text('Show These Keys', style: TextStyle(color: Colors.white)),
            ),
          ],
        );
      },
    );
  }

  void _addKey() async {
    final result = await showDialog<ApiKey>(
      context: context,
      builder: (context) => AddKeyDialog(
        initialFolderId: _selectedFolderId,
      ),
    );

    if (result != null && mounted) {
      final matchesSearch = _searchQuery.isEmpty ||
          result.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          result.service.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          result.environment.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          result.notes.toLowerCase().contains(_searchQuery.toLowerCase());
      final matchesFavorites = !_filterFavoritesOnly || result.isFavorite;
      final matchesExpiry = !_filterExpiringOnly || result.isExpired || result.isExpiringSoon;
      final matchesFolder = _selectedFolderId == null || result.folderId == _selectedFolderId;
      final matchesTag = _selectedTag == null || result.tags.contains(_selectedTag);

      if (!matchesSearch || !matchesFavorites || !matchesExpiry || !matchesFolder || !matchesTag) {
        setState(() {
          _searchController.clear();
          _searchQuery = '';
          _filterFavoritesOnly = false;
          _filterExpiringOnly = false;
          _selectedTag = null;
          if (result.folderId != null) {
            _selectedFolderId = result.folderId;
          } else {
            _selectedFolderId = null;
          }
        });
      }

      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('API Key "${result.name}" saved successfully!'),
          duration: const Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _copyToClipboard(ApiKey key) async {
    final settings = context.read<SettingsProvider>();
    final vaultProvider = context.read<VaultProvider>();
    final scaffoldMessenger = ScaffoldMessenger.of(context);

    ClipboardService.copyToClipboard(key.keyValue, clearAfter30s: settings.clearClipboardAfter30s);

    key.addUsageLog(UsageLog(timestamp: DateTime.now(), action: 'copied'));
    await vaultProvider.updateKey(key);

    scaffoldMessenger.hideCurrentSnackBar();
    scaffoldMessenger.showSnackBar(
      SnackBar(
        content: Text('Copied "${key.name}" to clipboard!'),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _toggleReveal(String keyId) {
    setState(() {
      if (_revealedKeys.contains(keyId)) {
        _revealedKeys.remove(keyId);
      } else {
        _revealedKeys.add(keyId);
      }
    });
  }

  void _showCreateVaultDialog(BuildContext context) {
    final nameController = TextEditingController();

    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text('Create New Vault'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Enter a name for your new vault. You will be prompted to set its master password on the next screen.',
                style: TextStyle(fontSize: 13, color: Colors.white70),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: nameController,
                decoration: InputDecoration(
                  labelText: 'Vault Name',
                  hintText: 'e.g., Work Vault',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                ),
                autofocus: true,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
              ElevatedButton(
                onPressed: () async {
                  final name = nameController.text.trim();
                  if (name.isEmpty) return;

                  final settings = dialogContext.read<SettingsProvider>();
                  final provider = dialogContext.read<VaultProvider>();

                  final id = 'vault_${DateTime.now().millisecondsSinceEpoch}';

                  if (dialogContext.mounted) {
                    Navigator.of(dialogContext).pop();
                  }

                  await settings.addVault(id, name);
                  await provider.switchVault(id);
                },
                child: const Text('Create'),
              ),
          ],
        );
      },
    );
  }

  Widget _buildDrawerContent() {
    return VaultDrawer(
      filterFavoritesOnly: _filterFavoritesOnly,
      selectedFolderId: _selectedFolderId,
      selectedTag: _selectedTag,
      onSelectAll: (_) {
        setState(() {
          _filterFavoritesOnly = false;
          _selectedFolderId = null;
          _selectedTag = null;
        });
      },
      onSelectFavorites: (_) {
        setState(() {
          _filterFavoritesOnly = true;
          _selectedFolderId = null;
          _selectedTag = null;
        });
      },
      onSelectFolder: (id) {
        setState(() {
          _filterFavoritesOnly = false;
          _selectedFolderId = id;
          _selectedTag = null;
        });
      },
      onSelectTag: (tag) {
        setState(() {
          _selectedTag = tag;
          _selectedFolderId = null;
        });
      },
      onCreateVault: () => _showCreateVaultDialog(context),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<VaultProvider>();
    final allKeys = provider.vault?.keys ?? [];

    final expiredCount = allKeys.where((k) => k.isExpired).length;
    final expiringSoonCount = allKeys.where((k) => k.isExpiringSoon).length;

    final filteredKeys = allKeys.where((k) {
      if (_filterFavoritesOnly && !k.isFavorite) return false;
      if (_filterExpiringOnly && !k.isExpired && !k.isExpiringSoon) return false;
      if (_selectedFolderId != null && k.folderId != _selectedFolderId) return false;
      if (_selectedTag != null && !k.tags.contains(_selectedTag)) return false;
      if (_searchQuery.isEmpty) return true;
      final query = _searchQuery.toLowerCase();
      return k.name.toLowerCase().contains(query) ||
          k.service.toLowerCase().contains(query) ||
          k.environment.toLowerCase().contains(query) ||
          k.notes.toLowerCase().contains(query);
    }).toList();

    final isDesktop = MediaQuery.of(context).size.width >= 800;

    Widget mainContent = Column(
      children: [
        // Search Box if there are keys
        if (allKeys.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search keys by name, service, env...',
                prefixIcon: const Icon(Icons.search, size: 20),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear, size: 18),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _searchQuery = '');
                        },
                      )
                    : null,
                filled: true,
                fillColor: const Color(0xFF1E1E28),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
              onChanged: (val) => setState(() => _searchQuery = val.trim()),
            ),
          ),

        // Expiry Warning Banner
        if (!_bannerDismissed)
          ExpirationBanner(
            expiredCount: expiredCount,
            expiringSoonCount: expiringSoonCount,
            filterExpiringOnly: _filterExpiringOnly,
            onToggleFilter: () => setState(() => _filterExpiringOnly = !_filterExpiringOnly),
            onDismiss: () => setState(() => _bannerDismissed = true),
          ),

        Expanded(
          child: allKeys.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: Colors.deepPurpleAccent.withValues(alpha: 0.1),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.key, size: 64, color: Colors.deepPurpleAccent),
                      ),
                      const SizedBox(height: 20),
                      const Text('No API keys yet', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      Text(
                        'Keep all your AI and service keys secure and offline.',
                        style: TextStyle(color: Colors.grey.shade400, fontSize: 14),
                      ),
                      const SizedBox(height: 24),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                        ),
                        onPressed: _addKey,
                        icon: const Icon(Icons.add),
                        label: const Text('Add Your First Key'),
                      ),
                    ],
                  ),
                )
              : filteredKeys.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              _searchQuery.isNotEmpty ? Icons.search_off : Icons.filter_list_off,
                              size: 48,
                              color: Colors.grey,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              _searchQuery.isNotEmpty
                                  ? 'No keys match "$_searchQuery"'
                                  : _selectedFolderId != null
                                      ? 'No keys in this folder'
                                      : _filterFavoritesOnly
                                          ? 'No favorite keys found'
                                          : _filterExpiringOnly
                                              ? 'No expiring keys found'
                                              : 'No matching keys',
                              textAlign: TextAlign.center,
                              style: const TextStyle(color: Colors.grey, fontSize: 16),
                            ),
                            const SizedBox(height: 16),
                            OutlinedButton.icon(
                              icon: const Icon(Icons.clear_all, size: 18),
                              label: const Text('Clear Filters & Show All Keys'),
                              onPressed: () {
                                setState(() {
                                  _searchController.clear();
                                  _searchQuery = '';
                                  _filterFavoritesOnly = false;
                                  _filterExpiringOnly = false;
                                  _selectedFolderId = null;
                                  _selectedTag = null;
                                });
                              },
                            ),
                          ],
                        ),
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: filteredKeys.length,
                      itemBuilder: (context, index) {
                        final key = filteredKeys[index];
                        return KeyCard(
                          apiKey: key,
                          isRevealed: _revealedKeys.contains(key.id),
                          onToggleReveal: () => _toggleReveal(key.id),
                          onToggleFavorite: () => provider.toggleFavorite(key.id),
                          onCopy: () => _copyToClipboard(key),
                        );
                      },
                    ),
        ),
      ],
    );

    return DropTarget(
      onDragEntered: (details) => setState(() => _isDragging = true),
      onDragExited: (details) => setState(() => _isDragging = false),
      onDragDone: (details) async {
        setState(() => _isDragging = false);
        if (details.files.isEmpty) return;

        final provider = context.read<VaultProvider>();
        final existingValues = provider.vault?.keys.map((k) => k.keyValue).toSet() ?? {};

        final file = File(details.files.first.path);
        final content = await file.readAsString();
        var keys = EnvParser.parseEnv(content);

        keys = keys.where((k) => !existingValues.contains(k.keyValue)).toList();

        if (!context.mounted) return;
        if (keys.isNotEmpty) {
          showDialog(
            context: context,
            builder: (_) => ImportConfirmationDialog(parsedKeys: keys),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('No new API keys found in the dropped file.')),
          );
        }
      },
      child: Stack(
        children: [
          Scaffold(
            appBar: AppBar(
              title: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text("D's API Saver", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  Consumer<SettingsProvider>(
                    builder: (context, settings, _) {
                      final vaultName = settings.availableVaults.firstWhere(
                        (v) => v['id'] == provider.activeVaultId,
                        orElse: () => {'name': 'Vault'},
                      )['name'] ?? 'Vault';
                      return Text(
                        vaultName,
                        style: const TextStyle(fontSize: 11, color: Colors.tealAccent, fontWeight: FontWeight.w500),
                      );
                    },
                  ),
                ],
              ),
              actions: [
                if (provider.isBiometricsSupported)
                  IconButton(
                    icon: Icon(
                      provider.hasHardwareBiometrics ? Icons.fingerprint : Icons.security,
                      color: provider.isBiometricsEnabled ? Colors.tealAccent : Colors.grey,
                    ),
                    tooltip: provider.hasHardwareBiometrics
                        ? (provider.isBiometricsEnabled ? 'Biometrics Enabled' : 'Enable Biometrics')
                        : (provider.isBiometricsEnabled ? 'Device Security Enabled' : 'Enable Device Security'),
                    onPressed: () => BiometricsDialog.show(context, provider),
                  ),
                IconButton(
                  icon: const Icon(Icons.file_upload_outlined),
                  tooltip: 'Export Vault',
                  onPressed: () => showDialog(context: context, builder: (_) => const ExportVaultDialog()),
                ),
                IconButton(
                  icon: const Icon(Icons.file_download_outlined),
                  tooltip: 'Import Vault',
                  onPressed: () => showDialog(context: context, builder: (_) => const ImportVaultDialog()),
                ),
                Consumer<SettingsProvider>(
                  builder: (context, settings, _) {
                    final vaults = settings.availableVaults;
                    final activeVaultName = vaults.firstWhere(
                      (v) => v['id'] == provider.activeVaultId,
                      orElse: () => {'name': 'Vault'},
                    )['name'] ?? 'Vault';

                    if (vaults.length <= 1) {
                      return IconButton(
                        icon: const Icon(Icons.lock_outline),
                        tooltip: 'Lock Vault',
                        onPressed: () => provider.lockVault(),
                      );
                    }

                    return PopupMenuButton<String>(
                      icon: const Icon(Icons.lock_outline),
                      tooltip: 'Lock / Switch Vault',
                      onSelected: (action) {
                        if (action == 'lock_current') {
                          provider.lockVault();
                        } else if (action.startsWith('switch_')) {
                          final targetId = action.substring('switch_'.length);
                          settings.setActiveVaultId(targetId);
                          provider.switchVault(targetId);
                        }
                      },
                      itemBuilder: (context) {
                        return [
                          PopupMenuItem<String>(
                            value: 'lock_current',
                            child: Row(
                              children: [
                                const Icon(Icons.lock, size: 18, color: Colors.amberAccent),
                                const SizedBox(width: 8),
                                Text('Lock $activeVaultName', style: const TextStyle(fontWeight: FontWeight.bold)),
                              ],
                            ),
                          ),
                          const PopupMenuDivider(),
                          ...vaults.where((v) => v['id'] != provider.activeVaultId).map((v) => PopupMenuItem<String>(
                            value: 'switch_${v['id']}',
                            child: Row(
                              children: [
                                const Icon(Icons.swap_horiz, size: 18, color: Colors.tealAccent),
                                const SizedBox(width: 8),
                                Expanded(child: Text('Switch to ${v['name']}')),
                              ],
                            ),
                          )),
                        ];
                      },
                    );
                  },
                ),
                IconButton(
                  icon: const Icon(Icons.settings_outlined),
                  tooltip: 'Settings',
                  onPressed: () => DashboardSettingsDialog.show(context),
                ),
              ],
            ),
            drawer: isDesktop ? null : _buildDrawerContent(),
            body: isDesktop
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(width: 250, child: _buildDrawerContent()),
                      Expanded(child: mainContent),
                    ],
                  )
                : mainContent,
            floatingActionButton: allKeys.isNotEmpty
                ? FloatingActionButton(
                    onPressed: _addKey,
                    child: const Icon(Icons.add),
                  )
                : null,
          ),
          if (_isDragging)
            Container(
              color: Colors.deepPurpleAccent.withValues(alpha: 0.2),
              child: const Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.file_download_outlined, size: 100, color: Colors.white),
                    SizedBox(height: 16),
                    Text(
                      'Drop .env file to import',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        decoration: TextDecoration.none,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
