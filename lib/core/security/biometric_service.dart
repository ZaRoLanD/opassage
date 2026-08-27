import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:opassage/core/auth/session_manager.dart';
import 'package:opassage/core/security/biometric_keys.dart';

class BiometricService {
  final LocalAuthentication _auth;
  final FlutterSecureStorage _storage;
  final SessionManager _sessionManager;

  BiometricService(this._sessionManager)
      : _auth = LocalAuthentication(),
        _storage = const FlutterSecureStorage(
          aOptions: AndroidOptions(encryptedSharedPreferences: true),
          iOptions: IOSOptions(
            accessibility: KeychainAccessibility.first_unlock,
          ),
        );

  /// Les préférences biométriques sont propres à chaque compte :
  /// l'empreinte activée pour un hôte ne doit ni déverrouiller ni
  /// masquer la proposition pour un autre compte du même appareil.
  /// Sans utilisateur courant (avant restauration de session), on
  /// retombe sur des clés globales inertes.
  String _key(String base) {
    final id = _sessionManager.currentUser?.id;
    return id == null ? base : '${base}_\$id';
  }

  // ── Disponibilité ────────────────────────────────

  Future<bool> isAvailable() async {
    try {
      final isDeviceSupported = await _auth.isDeviceSupported();
      final canCheckBiometrics = await _auth.canCheckBiometrics;
      final biometrics = await _auth.getAvailableBiometrics();
      return isDeviceSupported && canCheckBiometrics && biometrics.isNotEmpty;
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
    final value =
        await _storage.read(key: _key(BiometricKeys.biometricEnabled));
    return value == 'true';
  }

  Future<bool> isSetupCompleted() async {
    final value =
        await _storage.read(key: _key(BiometricKeys.biometricSetupCompleted));
    return value == 'true';
  }

  // ── Activation / Désactivation ───────────────────

  Future<void> enable() async {
    await _storage.write(
      key: _key(BiometricKeys.biometricEnabled),
      value: 'true',
    );
    await _markSetupCompleted();
  }

  Future<void> disable() async {
    await _storage.write(
      key: _key(BiometricKeys.biometricEnabled),
      value: 'false',
    );
    await _markSetupCompleted();
  }

  Future<void> dismissSetup() async {
    await _storage.write(
      key: _key(BiometricKeys.biometricEnabled),
      value: 'false',
    );
    await _markSetupCompleted();
  }

  Future<void> _markSetupCompleted() async {
    await _storage.write(
      key: _key(BiometricKeys.biometricSetupCompleted),
      value: 'true',
    );
  }
}
