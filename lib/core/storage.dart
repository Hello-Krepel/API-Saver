import 'dart:convert';
import 'dart:io';
import 'package:cryptography/cryptography.dart';
import 'package:path_provider/path_provider.dart';
import '../models/vault.dart';
import 'security.dart';

class StorageService {
  final SecurityService _securityService;

  StorageService(this._securityService);

  Future<File> _getVaultFile(String vaultId) async {
    final directory = await getApplicationDocumentsDirectory();
    final filename = vaultId == 'default'
        ? 'api_key_manager_vault.enc'
        : 'api_key_manager_vault_$vaultId.enc';
    final path = '${directory.path}/$filename';
    return File(path);
  }

  Future<File> _getSaltFile(String vaultId) async {
    final directory = await getApplicationDocumentsDirectory();
    final filename = vaultId == 'default'
        ? 'api_key_manager_salt.dat'
        : 'api_key_manager_salt_$vaultId.dat';
    final path = '${directory.path}/$filename';
    return File(path);
  }

  /// Checks if a vault already exists on this device.
  Future<bool> hasVault(String vaultId) async {
    final file = await _getVaultFile(vaultId);
    return file.exists();
  }

  /// Reads the vault and decrypts it using the provided secret key.
  Future<Vault> loadVault(SecretKey secretKey, String vaultId) async {
    final file = await _getVaultFile(vaultId);
    if (!await file.exists()) {
      return Vault();
    }

    final encryptedString = await file.readAsString();
    final decryptedJson =
        await _securityService.decryptData(encryptedString, secretKey);
    return Vault.fromJson(jsonDecode(decryptedJson));
  }

  /// Serializes and encrypts the vault to disk.
  Future<void> saveVault(
      Vault vault, SecretKey secretKey, String vaultId) async {
    final jsonString = jsonEncode(vault.toJson());
    final encryptedString =
        await _securityService.encryptData(jsonString, secretKey);

    final file = await _getVaultFile(vaultId);
    final temporaryFile = File(
      '${file.path}.${DateTime.now().microsecondsSinceEpoch}.tmp',
    );
    await temporaryFile.writeAsString(encryptedString, flush: true);
    await temporaryFile.rename(file.path);
  }

  /// Loads the salt used for deriving the master password key.
  Future<List<int>?> loadSalt(String vaultId) async {
    final file = await _getSaltFile(vaultId);
    if (!await file.exists()) {
      return null;
    }
    return await file.readAsBytes();
  }

  /// Saves the salt used for deriving the master password key.
  Future<void> saveSalt(List<int> salt, String vaultId) async {
    final file = await _getSaltFile(vaultId);
    await file.writeAsBytes(salt);
  }

  /// Permanently deletes the vault and salt files.
  Future<void> wipeStorage(String vaultId) async {
    final vaultFile = await _getVaultFile(vaultId);
    if (await vaultFile.exists()) {
      await vaultFile.delete();
    }

    final saltFile = await _getSaltFile(vaultId);
    if (await saltFile.exists()) {
      await saltFile.delete();
    }
  }
}
