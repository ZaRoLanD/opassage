import 'package:opassage/core/storage/secure_storage_service.dart';
import 'package:opassage/shared/models/user.dart';

/// Point d'entrée unique pour la gestion de session.
/// Aucune feature ne doit accéder directement à SecureStorageService.
///
/// Flux :
/// AuthNotifier → AuthRepository → SessionManager → SecureStorageService
class SessionManager {
  final SecureStorageService _storage;

  User? _currentUser;

  SessionManager(this._storage);

  // ── Tokens ──────────────────────────────────────

  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    await _storage.saveTokens(
      accessToken: accessToken,
      refreshToken: refreshToken,
    );
  }

  Future<String?> getAccessToken() async {
    return _storage.getAccessToken();
  }

  Future<String?> getRefreshToken() async {
    return _storage.getRefreshToken();
  }

  Future<void> updateAccessToken(String accessToken) async {
    await _storage.saveAccessToken(accessToken);
  }

  Future<bool> hasSession() async {
    return _storage.hasSession();
  }

  Future<bool> hasRefreshToken() async {
    return _storage.hasRefreshToken();
  }

  Future<bool> isRegistrationPending() {
    return _storage.isRegistrationPending();
  }

  Future<void> completeRegistration() {
    return _storage.setRegistrationPending(false);
  }

  // ── Utilisateur courant ──────────────────────────

  User? get currentUser => _currentUser;

  bool get hasCurrentUser => _currentUser != null;

  bool get isAuthenticated => _currentUser != null;

  void setCurrentUser(User user) {
    _currentUser = user;
  }

  void clearCurrentUser() {
    _currentUser = null;
  }

  // ── Session complète ─────────────────────────────

  /// Appelé au login : sauvegarde tokens + utilisateur en mémoire.
  Future<void> openSession({
    required String accessToken,
    required String refreshToken,
    required User user,
    bool registrationPending = false,
  }) async {
    await saveTokens(
      accessToken: accessToken,
      refreshToken: refreshToken,
    );
    await _storage.setRegistrationPending(registrationPending);
    setCurrentUser(user);
  }

  /// Appelé au démarrage par SplashPage :
  /// vérifie la session puis appelle GET /users/me via le repository.
  /// Retourne null si pas de session ou si l'appel échoue.
  Future<User?> restoreUser(Future<User> Function() getCurrentUser) async {
    if (!await hasSession()) return null;

    try {
      final user = await getCurrentUser();
      _currentUser = user;
      return user;
    } catch (_) {
      // Token expiré ou réseau — AuthInterceptor gère le refresh
      // Si on arrive ici, le refresh a échoué → on nettoie
      await closeSession();
      return null;
    }
  }

  /// Appelé au logout : efface tokens + utilisateur.
  Future<void> closeSession() async {
    await _storage.clearSession();
    clearCurrentUser();
  }
}
