import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';

class BiometricService {
  final LocalAuthentication _auth = LocalAuthentication();
  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

  String _getTokenKey(String vaultId) {
    return vaultId == 'default' ? 'ds_api_saver_bio_token' : 'ds_api_saver_bio_token_$vaultId';
  }

  /// Checks whether the device hardware supports biometrics or device credentials.
  Future<bool> isBiometricsSupported() async {
    try {
      final isSupported = await _auth.isDeviceSupported();
      final canCheck = await _auth.canCheckBiometrics;
      return isSupported || canCheck;
    } catch (_) {
      return false;
    }
  }

  /// Checks if hardware biometrics (fingerprint/face/iris) are enrolled on the device.
  Future<bool> hasHardwareBiometrics() async {
    try {
      final canCheck = await _auth.canCheckBiometrics;
      if (!canCheck) return false;
      final available = await _auth.getAvailableBiometrics();
      return available.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  /// Prompts the user with the native biometric / device security authentication dialog.
  Future<bool> authenticate({String? reason}) async {
    try {
      final hasBio = await hasHardwareBiometrics();
      final defaultReason = hasBio
          ? 'Scan your fingerprint or face to unlock D\'s API Saver'
          : 'Authenticate with device lock (PIN / Pattern / Password) to unlock D\'s API Saver';
      return await _auth.authenticate(
        localizedReason: reason ?? defaultReason,
        options: const AuthenticationOptions(
          biometricOnly: false,
          stickyAuth: true,
          useErrorDialogs: true,
        ),
      );
    } on PlatformException catch (_) {
      return false;
    } catch (_) {
      return false;
    }
  }

  /// Checks whether biometric unlock is currently enabled and configured for a specific vault.
  Future<bool> isBiometricsEnabled(String vaultId) async {
    try {
      final token = await _secureStorage.read(key: _getTokenKey(vaultId));
      return token != null && token.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  /// Saves the master password in hardware-backed secure storage.
  Future<void> enableBiometrics(String masterPassword, String vaultId) async {
    await _secureStorage.write(key: _getTokenKey(vaultId), value: masterPassword);
  }

  /// Retrieves the saved master password after biometric authentication.
  Future<String?> getSavedPassword(String vaultId) async {
    try {
      return await _secureStorage.read(key: _getTokenKey(vaultId));
    } catch (_) {
      return null;
    }
  }

  /// Disables biometric unlock and purges the stored key from Keystore.
  Future<void> disableBiometrics(String vaultId) async {
    await _secureStorage.delete(key: _getTokenKey(vaultId));
  }
}
