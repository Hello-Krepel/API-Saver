import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SettingsProvider with ChangeNotifier {
  static const String _autoLockKey = 'auto_lock_minutes';
  static const String _clearClipboardKey = 'clear_clipboard_30s';
  static const String _deadManSwitchKey = 'dead_man_switch_days';
  static const String _lastUnlockTimeKey = 'last_unlock_time_epoch';
  static const String _activeVaultIdKey = 'active_vault_id';
  static const String _availableVaultsKey = 'available_vaults_json';
  static const String _browserBridgeEnabledKey = 'browser_bridge_enabled';
  static const String _browserPairingTokenKey = 'browser_pairing_token';
  static const String _browserPairingPinKey = 'browser_pairing_pin';

  int _autoLockMinutes = 5; // Default 5 minutes. 0 means disabled.
  int get autoLockMinutes => _autoLockMinutes;

  bool _clearClipboardAfter30s = true; // Default true
  bool get clearClipboardAfter30s => _clearClipboardAfter30s;

  int _deadManSwitchDays = 0; // Default 0 means disabled.
  int get deadManSwitchDays => _deadManSwitchDays;

  int _lastUnlockTimeEpoch = 0;
  int get lastUnlockTimeEpoch => _lastUnlockTimeEpoch;

  String _activeVaultId = 'default';
  String get activeVaultId => _activeVaultId;

  List<Map<String, String>> _availableVaults = [
    {'id': 'default', 'name': 'Main Vault'}
  ];
  List<Map<String, String>> get availableVaults => _availableVaults;

  bool _isCompanionBridgeEnabled = false;
  bool get isCompanionBridgeEnabled => _isCompanionBridgeEnabled;

  String _browserPairingToken = '';
  String get companionPairingToken => _browserPairingToken;

  String _browserPairingPin = '';
  String get companionPairingPin => _browserPairingPin;

  SettingsProvider() {
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.containsKey(_autoLockKey)) {
      _autoLockMinutes = prefs.getInt(_autoLockKey) ?? 5;
    }
    if (prefs.containsKey(_clearClipboardKey)) {
      _clearClipboardAfter30s = prefs.getBool(_clearClipboardKey) ?? true;
    }
    if (prefs.containsKey(_deadManSwitchKey)) {
      _deadManSwitchDays = prefs.getInt(_deadManSwitchKey) ?? 0;
    }
    if (prefs.containsKey(_lastUnlockTimeKey)) {
      _lastUnlockTimeEpoch = prefs.getInt(_lastUnlockTimeKey) ?? 0;
    }
    if (prefs.containsKey(_activeVaultIdKey)) {
      _activeVaultId = prefs.getString(_activeVaultIdKey) ?? 'default';
    }
    if (prefs.containsKey(_availableVaultsKey)) {
      try {
        final jsonString = prefs.getString(_availableVaultsKey);
        if (jsonString != null) {
          final List<dynamic> decoded = jsonDecode(jsonString);
          _availableVaults =
              decoded.map((e) => Map<String, String>.from(e)).toList();
        }
      } catch (e) {
        // Fallback to default
      }
    }
    _isCompanionBridgeEnabled =
        prefs.getBool(_browserBridgeEnabledKey) ?? false;
    _browserPairingToken = prefs.getString(_browserPairingTokenKey) ?? '';
    if (!RegExp(r'^[a-f0-9]{32}$').hasMatch(_browserPairingToken)) {
      _browserPairingToken = _generateToken();
      await prefs.setString(_browserPairingTokenKey, _browserPairingToken);
    }
    _browserPairingPin = prefs.getString(_browserPairingPinKey) ?? '';
    if (!RegExp(r'^[0-9]{6}$').hasMatch(_browserPairingPin)) {
      _browserPairingPin = _generatePin();
      await prefs.setString(_browserPairingPinKey, _browserPairingPin);
    }
    notifyListeners();
  }

  Future<void> setAutoLockMinutes(int minutes) async {
    _autoLockMinutes = minutes;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_autoLockKey, minutes);
    notifyListeners();
  }

  Future<void> setClearClipboardAfter30s(bool value) async {
    _clearClipboardAfter30s = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_clearClipboardKey, value);
    notifyListeners();
  }

  Future<void> setDeadManSwitchDays(int days) async {
    _deadManSwitchDays = days;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_deadManSwitchKey, days);
    notifyListeners();
  }

  Future<void> updateLastUnlockTime() async {
    _lastUnlockTimeEpoch = DateTime.now().millisecondsSinceEpoch;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_lastUnlockTimeKey, _lastUnlockTimeEpoch);
    notifyListeners();
  }

  Future<void> setActiveVaultId(String id) async {
    _activeVaultId = id;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_activeVaultIdKey, id);
    notifyListeners();
  }

  Future<void> addVault(String id, String name) async {
    _availableVaults.add({'id': id, 'name': name});
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_availableVaultsKey, jsonEncode(_availableVaults));
    notifyListeners();
  }

  Future<void> removeVault(String id) async {
    _availableVaults.removeWhere((v) => v['id'] == id);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_availableVaultsKey, jsonEncode(_availableVaults));
    notifyListeners();
  }

  Future<void> setCompanionBridgeEnabled(bool enabled) async {
    _isCompanionBridgeEnabled = enabled;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_browserBridgeEnabledKey, enabled);
    notifyListeners();
  }

  Future<void> regeneratePairingToken() async {
    _browserPairingToken = _generateToken();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_browserPairingTokenKey, _browserPairingToken);
    notifyListeners();
  }

  Future<void> regeneratePairingPin() async {
    _browserPairingPin = _generatePin();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_browserPairingPinKey, _browserPairingPin);
    notifyListeners();
  }

  static String _generatePin() {
    final rand = Random.secure();
    return rand.nextInt(1000000).toString().padLeft(6, '0');
  }

  static String _generateToken() {
    final rand = Random.secure();
    return List<int>.generate(16, (_) => rand.nextInt(256))
        .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
        .join();
  }
}
