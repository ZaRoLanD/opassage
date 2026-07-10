import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:opassage/core/security/biometric_keys.dart';

class BiometricService {
  final LocalAuthentication _auth;
  final FlutterSecureStorage _storage;

  BiometricService()
      : _auth = LocalAuthentication(),
        _storage = const FlutterSecureStorage(
          aOptions: AndroidOptions(encryptedSharedPreferences: true),
          iOptions: IOSOptions(
            accessibility: KeychainAccessibility.first_unlock,
          ),
        );

  // ── Disponibilité ────────────────────────────────

  Future<bool> isAvailable() async {
    try {
      final canCheck = await _auth.canCheckBiometrics;
      final isDeviceSupported = await _auth.isDeviceSupported();
      if (!canCheck || !isDeviceSupported) return false;
      final biometrics = await _auth.getAvailableBiometrics();
      return biometrics.isNotEmpty;
    } on PlatformException {
      return false;
    }
  }

  // ── Authentification ─────────────────────────────

  Future<bool> authenticate() async {
    try {
      if (kDebugMode) debugPrint('=== BIOMETRIC START ===');

      final canCheck = await _auth.canCheckBiometrics;
      if (kDebugMode) debugPrint('canCheckBiometrics = $canCheck');

      final supported = await _auth.isDeviceSupported();
      if (kDebugMode) debugPrint('isDeviceSupported = $supported');

      final biometrics = await _auth.getAvailableBiometrics();
      if (kDebugMode) debugPrint('availableBiometrics = $biometrics');

      if (kDebugMode) debugPrint('Calling authenticate()...');

      final result = await _auth.authenticate(
        localizedReason: "Déverrouiller O'Passage",
        options: const AuthenticationOptions(
          biometricOnly: true,
          stickyAuth: true,
          sensitiveTransaction: true,
        ),
      );

      if (kDebugMode) debugPrint('authenticate() returned: $result');
      return result;
    } on PlatformException catch (e) {
      if (kDebugMode) {
        debugPrint('========================');
        debugPrint('PlatformException');
        debugPrint('code    : ${e.code}');
        debugPrint('message : ${e.message}');
        debugPrint('details : ${e.details}');
        debugPrint('========================');
      }
      return false;
    }
  }

  // ── État biométrie ───────────────────────────────

  Future<bool> isEnabled() async {
    final value = await _storage.read(key: BiometricKeys.biometricEnabled);
    return value == 'true';
  }

  Future<bool> isSetupCompleted() async {
    final value =
        await _storage.read(key: BiometricKeys.biometricSetupCompleted);
    return value == 'true';
  }

  // ── Activation / Désactivation ───────────────────

  Future<void> enable() async {
    await _storage.write(
      key: BiometricKeys.biometricEnabled,
      value: 'true',
    );
    await _markSetupCompleted();
  }

  Future<void> disable() async {
    await _storage.write(
      key: BiometricKeys.biometricEnabled,
      value: 'false',
    );
    await _markSetupCompleted();
  }

  Future<void> dismissSetup() async {
    await _storage.write(
      key: BiometricKeys.biometricEnabled,
      value: 'false',
    );
    await _markSetupCompleted();
  }

  Future<void> _markSetupCompleted() async {
    await _storage.write(
      key: BiometricKeys.biometricSetupCompleted,
      value: 'true',
    );
  }
}
