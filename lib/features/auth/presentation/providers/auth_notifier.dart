import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:opassage/core/api/dio_provider.dart';
import 'package:opassage/core/auth/session_manager.dart';
import 'package:opassage/features/auth/data/datasource/auth_remote_datasource.dart';
import 'package:opassage/features/auth/data/repository/auth_repository.dart';
import 'package:opassage/features/auth/data/service/firebase_phone_auth_service.dart';
import 'package:opassage/features/auth/data/service/google_auth_service.dart';
import 'package:opassage/features/auth/presentation/providers/auth_state.dart';
import 'package:opassage/features/notifications/data/service/push_notification_service.dart';
import 'package:opassage/features/notifications/presentation/providers/notification_providers.dart';

// ── Providers ────────────────────────────────────

final authRemoteDatasourceProvider = Provider<AuthRemoteDatasource>((ref) {
  return AuthRemoteDatasource(ref.watch(dioProvider));
});

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(
    datasource: ref.watch(authRemoteDatasourceProvider),
    sessionManager: ref.watch(sessionManagerProvider),
  );
});

final googleAuthServiceProvider = Provider<GoogleAuthService>((ref) {
  return GoogleAuthService();
});

final firebasePhoneAuthServiceProvider =
    Provider<FirebasePhoneAuthService>((ref) {
  return FirebasePhoneAuthService();
});

final authNotifierProvider =
    StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier(
    repository: ref.watch(authRepositoryProvider),
    sessionManager: ref.watch(sessionManagerProvider),
    googleAuthService: ref.watch(googleAuthServiceProvider),
    pushNotifications: ref.watch(pushNotificationServiceProvider),
  );
});

// ── Notifier ─────────────────────────────────────

class AuthNotifier extends StateNotifier<AuthState> {
  final AuthRepository _repository;
  final SessionManager _sessionManager;
  final GoogleAuthService _googleAuthService;
  final PushNotificationService _pushNotifications;

  AuthNotifier({
    required AuthRepository repository,
    required SessionManager sessionManager,
    required GoogleAuthService googleAuthService,
    required PushNotificationService pushNotifications,
  })  : _repository = repository,
        _sessionManager = sessionManager,
        _googleAuthService = googleAuthService,
        _pushNotifications = pushNotifications,
        super(const AuthState.initial());

  Future<void> login({
    required String identifier,
    required String password,
  }) async {
    state = const AuthState.loading();

    // 1. POST /auth/login → tokens sauvegardés
    final (session, failure) = await _repository.login(
      identifier: identifier,
      password: password,
    );

    if (failure != null) {
      state = AuthState.failure(failure.message);
      return;
    }

    // 2. GET /auth/me → profil complet depuis le backend
    try {
      final user = await _repository.getCurrentUser();
      _sessionManager.setCurrentUser(user);
      state = AuthState.authenticated(user);
    } catch (_) {
      // /auth/me a échoué — fallback sur le user du login
      state = AuthState.authenticated(session!.user);
    }
    await _pushNotifications.registerCurrentDevice();
  }

  Future<void> loginWithGoogle() async {
    state = const AuthState.loading();

    try {
      final firebaseIdToken =
          await _googleAuthService.signInAndGetFirebaseIdToken();
      if (firebaseIdToken == null || firebaseIdToken.isEmpty) {
        state = const AuthState.initial();
        return;
      }

      final (session, failure) = await _repository.loginWithGoogle(
        firebaseIdToken: firebaseIdToken,
      );

      if (failure != null) {
        state = AuthState.failure(failure.message);
        return;
      }

      state = AuthState.authenticated(session!.user);
      await _pushNotifications.registerCurrentDevice();
    } catch (e) {
      state = AuthState.failure(
        e.toString().replaceFirst('Exception: ', ''),
      );
    }
  }

  Future<void> register({
    required String firstName,
    required String lastName,
    String? email,
    String? phoneNumber,
    required String password,
    required String role,
  }) async {
    state = const AuthState.loading();

    final (session, failure) = await _repository.register(
      firstName: firstName,
      lastName: lastName,
      email: email,
      phoneNumber: phoneNumber,
      password: password,
      role: role,
    );

    if (failure != null) {
      state = AuthState.failure(failure.message);
      return;
    }

    state = AuthState.authenticated(session!.user);
    await _pushNotifications.registerCurrentDevice();
  }

  Future<void> confirmFirebaseEmail() async {
    await _runVerificationUpdate(_repository.confirmFirebaseEmail);
  }

  Future<void> sendVerificationEmail() async {
    await _runVerificationUpdate(_repository.sendVerificationEmail);
  }

  Future<void> confirmFirebasePhone(String firebaseIdToken) async {
    await _runVerificationUpdate(
      () => _repository.confirmFirebasePhone(firebaseIdToken),
    );
  }

  Future<void> sendWhatsappOtp() async {
    await _runVerificationUpdate(_repository.sendWhatsappOtp);
  }

  Future<void> verifyWhatsappOtp(String code) async {
    await _runVerificationUpdate(() => _repository.verifyWhatsappOtp(code));
  }

  Future<void> refreshVerificationStatus() async {
    await _runVerificationUpdate(_repository.refreshVerificationStatus);
  }

  Future<String?> updateVerificationContacts({
    required String email,
    required String phoneNumber,
  }) async {
    final currentUser = _sessionManager.currentUser;
    if (currentUser == null) return 'Session utilisateur introuvable';

    state = const AuthState.loading();
    try {
      final user = await _repository.updateProfile(
        fullName: '${currentUser.firstName} ${currentUser.lastName}'.trim(),
        email: email,
        phoneNumber: phoneNumber,
      );
      state = AuthState.authenticated(user);
      return null;
    } catch (error) {
      state = AuthState.authenticated(currentUser);
      return error.toString().replaceFirst('Exception: ', '');
    }
  }

  Future<void> _runVerificationUpdate(Future<dynamic> Function() action) async {
    state = const AuthState.loading();
    try {
      final user = await action();
      state = AuthState.authenticated(user);
    } catch (e) {
      state = AuthState.failure(e.toString().replaceFirst('Exception: ', ''));
    }
  }

  Future<void> logout() async {
    await _pushNotifications.unregisterCurrentDevice();
    try {
      await _googleAuthService.signOut();
    } catch (_) {
      // La session O'Passage doit rester fermable même si Google est indisponible.
    }
    await _repository.logout();
    state = const AuthState.unauthenticated();
  }

  void resetError() {
    state = const AuthState.initial();
  }
}
