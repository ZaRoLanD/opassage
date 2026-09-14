import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:opassage/core/auth/session_manager.dart';
import 'package:opassage/core/security/biometric_keys.dart';
import 'package:shared_preferences/shared_preferences.dart';

typedef BiometricPreferencesLoader = Future<SharedPreferences> Function();

class BiometricService {
  final LocalAuthentication _auth;
  final FlutterSecureStorage _legacyStorage;
  final SessionManager _sessionManager;
  final BiometricPreferencesLoader _preferencesLoader;

  BiometricService(
    this._sessionManager, {
    LocalAuthentication? auth,
    FlutterSecureStorage? legacyStorage,
    BiometricPreferencesLoader? preferencesLoader,
  })  : _auth = auth ?? LocalAuthentication(),
        _legacyStorage = legacyStorage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(encryptedSharedPreferences: true),
              iOptions: IOSOptions(
                accessibility: KeychainAccessibility.first_unlock,
              ),
            ),
        _preferencesLoader = preferencesLoader ?? SharedPreferences.getInstance;

  /// Les préférences biométriques sont propres à chaque compte :
  /// l'empreinte activée pour un hôte ne doit ni déverrouiller ni
  /// masquer la proposition pour un autre compte du même appareil.
  /// Sans utilisateur courant (avant restauration de session), on retombe sur
  /// des clés globales inertes. L'ancienne version échappait `$id` et écrivait
  /// donc tous les comptes dans la même clé littérale ; `_readFlag` migre cette
  /// valeur à la première lecture.
  String _key(String base) {
    final id = _sessionManager.currentUser?.id;
    return id == null ? base : '${base}_$id';
  }

  String _legacyKey(String base) => '${base}_\$id';

  // ── Disponibilité ────────────────────────────────

  Future<bool> isAvailable() async {
    try {
      // isDeviceSupported couvre la biométrie mais aussi le code, schéma ou mot
      // de passe système. Ces méthodes restent disponibles quand un constructeur
      // ne déclare pas correctement son capteur biométrique à Flutter.
      return await _auth.isDeviceSupported();
    } on Object {
      return false;
    }
  }

  // ── Authentification ─────────────────────────────

  Future<bool> authenticate() async {
    try {
      if (kDebugMode) debugPrint('=== BIOMETRIC START ===');

      final supported = await _auth.isDeviceSupported();
      if (kDebugMode) debugPrint('isDeviceSupported = $supported');

      if (!supported) return false;

      if (kDebugMode) debugPrint('Calling authenticate()...');

      final result = await _auth.authenticate(
        localizedReason: "Déverrouiller O'Passage",
        biometricOnly: false,
        persistAcrossBackgrounding: true,
        sensitiveTransaction: true,
      );

      if (kDebugMode) debugPrint('authenticate() returned: $result');
      return result;
    } on LocalAuthException catch (e) {
      if (kDebugMode) {
        debugPrint('LocalAuthException: ${e.code.name} - ${e.description}');
      }
      return false;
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
    return _readFlag(BiometricKeys.biometricEnabled);
  }

  Future<bool> isSetupCompleted() async {
    return _readFlag(BiometricKeys.biometricSetupCompleted);
  }

  // ── Activation / Désactivation ───────────────────

  Future<void> enable() async {
    final preferences = await _preferencesLoader();
    await preferences.setBool(_key(BiometricKeys.biometricEnabled), true);
    await _markSetupCompleted();
  }

  Future<void> disable() async {
    final preferences = await _preferencesLoader();
    await preferences.setBool(_key(BiometricKeys.biometricEnabled), false);
    await _markSetupCompleted();
  }

  Future<void> dismissSetup() async {
    final preferences = await _preferencesLoader();
    await preferences.setBool(_key(BiometricKeys.biometricEnabled), false);
    await _markSetupCompleted();
  }

  Future<void> _markSetupCompleted() async {
    final preferences = await _preferencesLoader();
    await preferences.setBool(
      _key(BiometricKeys.biometricSetupCompleted),
      true,
    );
  }

  Future<bool> _readFlag(String base) async {
    final preferences = await _preferencesLoader();
    final currentKey = _key(base);
    if (preferences.containsKey(currentKey)) {
      return preferences.getBool(currentKey) ?? false;
    }

    // Migration depuis flutter_secure_storage et depuis l'ancienne clé
    // partagée contenant littéralement "$id".
    try {
      final currentAccountValue = await _legacyStorage.read(key: currentKey);
      final legacyKey = _legacyKey(base);
      final legacySharedValue = currentAccountValue == null
          ? await _legacyStorage.read(key: legacyKey)
          : null;
      final oldValue = currentAccountValue ?? legacySharedValue;
      if (oldValue != null) {
        final enabled = oldValue == 'true';
        await preferences.setBool(currentKey, enabled);
        if (legacySharedValue != null) {
          // L'ancienne clé était commune à tous les comptes. Elle ne peut être
          // attribuée qu'au compte courant, puis doit disparaître.
          await _legacyStorage.delete(key: legacyKey);
        }
        return enabled;
      }
    } on PlatformException {
      // Un coffre Android devenu illisible ne doit pas bloquer l'ouverture.
    }
    return false;
  }
}
