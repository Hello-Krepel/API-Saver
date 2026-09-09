import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cryptography/cryptography.dart';
import 'package:flutter/foundation.dart';
import '../core/biometric_service.dart';
import '../core/security.dart';
import '../core/storage.dart';
import '../core/widget_service.dart';
import '../models/api_key.dart';
import '../models/vault.dart';

class VaultProvider with ChangeNotifier {
  final SecurityService _securityService = SecurityService();
  final BiometricService _biometricService = BiometricService();
  late final StorageService _storageService;

  late String _activeVaultId;
  String get activeVaultId => _activeVaultId;

  VaultProvider() {
    _storageService = StorageService(_securityService);
    _checkExistingVault();
  }

  bool _isInitialized = false;
  bool get isInitialized => _isInitialized;

  bool _hasVault = false;
  bool get hasVault => _hasVault;

  bool _isUnlocked = false;
  bool get isUnlocked => _isUnlocked;

  bool _isBiometricsSupported = false;
  bool get isBiometricsSupported => _isBiometricsSupported;

  bool _isBiometricsEnabled = false;
  bool get isBiometricsEnabled => _isBiometricsEnabled;

  Vault? _vault;
  Vault? get vault => _vault;

  SecretKey? _secretKey;
  String? _cachedPassword;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  Future<void> _checkExistingVault() async {
    final prefs = await SharedPreferences.getInstance();
    _activeVaultId = prefs.getString('active_vault_id') ?? 'default';

    _hasVault = await _storageService.hasVault(_activeVaultId);
    _isBiometricsSupported = await _biometricService.isBiometricsSupported();
    _isBiometricsEnabled = await _biometricService.isBiometricsEnabled(_activeVaultId);
    _isInitialized = true;
    notifyListeners();
  }

  Future<void> switchVault(String vaultId) async {
    lockVault(); // lock current vault
    _isInitialized = false;
    notifyListeners();

    _activeVaultId = vaultId;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('active_vault_id', vaultId);

    _hasVault = await _storageService.hasVault(_activeVaultId);
    _isBiometricsEnabled = await _biometricService.isBiometricsEnabled(_activeVaultId);
    _isInitialized = true;
    notifyListeners();
  }

  /// Setup a new vault with a master password.
  Future<bool> setupVault(String password) async {
    try {
      final keyData = await _securityService.deriveKey(password);
      _secretKey = keyData['key'] as SecretKey;
      await _storageService.saveSalt(keyData['salt'] as List<int>, _activeVaultId);
      
      _vault = Vault();
      await _storageService.saveVault(_vault!, _secretKey!, _activeVaultId);
      
      _cachedPassword = password;
      _hasVault = true;
      _isUnlocked = true;
      _errorMessage = null;
      WidgetService().updateWidget(vault: _vault, isUnlocked: true);
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = "Failed to setup vault: ${e.toString()}";
      notifyListeners();
      return false;
    }
  }

  /// Unlock an existing vault with the master password.
  Future<bool> unlockVault(String password) async {
    try {
      final salt = await _storageService.loadSalt(_activeVaultId);
      if (salt == null) throw Exception("No vault setup found.");

      final keyData = await _securityService.deriveKey(password, salt: salt);
      _secretKey = keyData['key'] as SecretKey;

      _vault = await _storageService.loadVault(_secretKey!, _activeVaultId);
      _cachedPassword = password;
      _isUnlocked = true;
      _errorMessage = null;
      WidgetService().updateWidget(vault: _vault, isUnlocked: true);
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = "Invalid master password or corrupted vault.";
      _isUnlocked = false;
      notifyListeners();
      return false;
    }
  }

  /// Unlock the vault using device biometrics if enabled.
  Future<bool> unlockWithBiometrics() async {
    if (!_isBiometricsEnabled) return false;

    final authenticated = await _biometricService.authenticate();
    if (!authenticated) return false;

    final savedPassword = await _biometricService.getSavedPassword(_activeVaultId);
    if (savedPassword == null) {
      _isBiometricsEnabled = false;
      notifyListeners();
      return false;
    }

    return await unlockVault(savedPassword);
  }

  /// Enables or disables biometric unlock.
  Future<bool> setBiometricsEnabled(bool enable, {String? password}) async {
    final effectivePassword = password ?? _cachedPassword;
    if (enable) {
      if (effectivePassword == null) return false;
      await _biometricService.enableBiometrics(effectivePassword, _activeVaultId);
      _isBiometricsEnabled = true;
    } else {
      await _biometricService.disableBiometrics(_activeVaultId);
      _isBiometricsEnabled = false;
    }
    notifyListeners();
    return true;
  }

  /// Lock the vault, removing keys from memory.
  void lockVault() {
    _secretKey = null;
    _vault = null;
    _cachedPassword = null;
    _isUnlocked = false;
    WidgetService().updateWidget(vault: null, isUnlocked: false);
    notifyListeners();
  }

  /// Permanently wipe the active vault and all data.
  Future<void> wipeVault() async {
    await _storageService.wipeStorage(_activeVaultId);
    if (_isBiometricsEnabled) {
      await _biometricService.disableBiometrics(_activeVaultId);
    }
    _isBiometricsEnabled = false;
    _hasVault = false;
    lockVault(); // clears memory state
  }

  /// Add a new API key to the vault and save.
  Future<void> addKey(ApiKey key) async {
    if (_vault == null || _secretKey == null) return;
    _vault!.keys.add(key);
    await _save();
  }

  /// Add a new folder.
  Future<void> addFolder(VaultFolder folder) async {
    if (_vault == null || _secretKey == null) return;
    _vault!.folders.add(folder);
    await _save();
  }

  /// Update an existing folder.
  Future<void> updateFolder(VaultFolder updatedFolder) async {
    if (_vault == null || _secretKey == null) return;
    final index = _vault!.folders.indexWhere((f) => f.id == updatedFolder.id);
    if (index != -1) {
      _vault!.folders[index] = updatedFolder;
      await _save();
    }
  }

  /// Delete a folder and remove its reference from keys.
  Future<void> deleteFolder(String id) async {
    if (_vault == null || _secretKey == null) return;
    _vault!.folders.removeWhere((f) => f.id == id);
    for (var key in _vault!.keys) {
      if (key.folderId == id) {
        key.folderId = null;
      }
    }
    await _save();
  }

  /// Update an existing API key.
  Future<void> updateKey(ApiKey updatedKey) async {
    if (_vault == null || _secretKey == null) return;
    final index = _vault!.keys.indexWhere((k) => k.id == updatedKey.id);
    if (index != -1) {
      _vault!.keys[index] = updatedKey;
      await _save();
    }
  }

  /// Toggle favorite status of an API key.
  Future<void> toggleFavorite(String id) async {
    if (_vault == null || _secretKey == null) return;
    final index = _vault!.keys.indexWhere((k) => k.id == id);
    if (index != -1) {
      _vault!.keys[index].isFavorite = !_vault!.keys[index].isFavorite;
      await _save();
    }
  }

  /// Delete an API key from the vault.
  Future<void> deleteKey(String id) async {
    if (_vault == null || _secretKey == null) return;
    _vault!.keys.removeWhere((k) => k.id == id);
    await _save();
  }

  /// Exports the current vault encrypted with the given [exportPassword].
  Future<String> exportVault(String exportPassword) async {
    if (_vault == null) throw Exception('Vault is not unlocked.');
    final vaultJson = jsonEncode(_vault!.toJson());
    return await _securityService.createExportBundle(vaultJson, exportPassword);
  }

  /// Imports an encrypted vault bundle.
  /// If [merge] is true, keys will be merged with current keys.
  /// If [merge] is false, the current vault is replaced.
  Future<int> importVault(String bundleJson, String exportPassword, {bool merge = true}) async {
    if (_vault == null || _secretKey == null) throw Exception('Vault is not unlocked.');

    final decryptedJson = await _securityService.decryptExportBundle(bundleJson, exportPassword);
    final importedVault = Vault.fromJson(jsonDecode(decryptedJson));

    int count = 0;
    if (merge) {
      for (final importedKey in importedVault.keys) {
        final existingIndex = _vault!.keys.indexWhere((k) => k.id == importedKey.id || (k.name == importedKey.name && k.service == importedKey.service));
        if (existingIndex != -1) {
          _vault!.keys[existingIndex] = importedKey;
        } else {
          _vault!.keys.add(importedKey);
        }
        count++;
      }
      for (final importedFolder in importedVault.folders) {
        if (!_vault!.folders.any((f) => f.id == importedFolder.id)) {
          _vault!.folders.add(importedFolder);
        }
      }
    } else {
      _vault!.keys = importedVault.keys;
      _vault!.folders = importedVault.folders;
      count = _vault!.keys.length;
    }

    await _save();
    return count;
  }

  Future<void> _save() async {
    if (_vault != null && _secretKey != null) {
      await _storageService.saveVault(_vault!, _secretKey!, _activeVaultId);
      WidgetService().updateWidget(vault: _vault, isUnlocked: _isUnlocked);
      notifyListeners();
    }
  }
}
