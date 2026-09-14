import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:opassage/core/api/dio_provider.dart';
import 'package:opassage/core/auth/session_manager.dart';
import 'package:opassage/features/auth/data/datasource/auth_remote_datasource.dart';
import 'package:opassage/features/auth/data/repository/auth_repository.dart';
import 'package:opassage/features/auth/data/service/facebook_auth_service.dart';
import 'package:opassage/features/auth/data/service/firebase_phone_auth_service.dart';
import 'package:opassage/features/auth/data/service/firebase_identity_service.dart';
import 'package:opassage/features/auth/data/service/google_auth_service.dart';
import 'package:opassage/features/auth/data/service/pending_otp_service.dart';
import 'package:opassage/features/auth/presentation/providers/auth_state.dart';
import 'package:opassage/features/notifications/data/service/push_notification_service.dart';
import 'package:opassage/features/notifications/presentation/providers/notification_providers.dart';
import 'package:opassage/shared/models/user.dart';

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

final facebookAuthServiceProvider = Provider<FacebookAuthService>((ref) {
  return FacebookAuthService();
});

final pendingOtpServiceProvider = Provider<PendingOtpService>((ref) {
  return PendingOtpService(ref.watch(secureStorageProvider));
});

final firebasePhoneAuthServiceProvider =
    Provider<FirebasePhoneAuthService>((ref) {
  return FirebasePhoneAuthService();
});

final firebaseIdentityServiceProvider =
    Provider<FirebaseIdentityService>((ref) {
  return FirebaseIdentityService();
});

final authNotifierProvider =
    StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier(
    repository: ref.watch(authRepositoryProvider),
    sessionManager: ref.watch(sessionManagerProvider),
    googleAuthService: ref.watch(googleAuthServiceProvider),
    facebookAuthService: ref.watch(facebookAuthServiceProvider),
    firebaseIdentityService: ref.watch(firebaseIdentityServiceProvider),
    pushNotifications: ref.watch(pushNotificationServiceProvider),
  );
});

// ── Notifier ─────────────────────────────────────

class AuthNotifier extends StateNotifier<AuthState> {
  final AuthRepository _repository;
  final SessionManager _sessionManager;
  final GoogleAuthService _googleAuthService;
  final FacebookAuthService _facebookAuthService;
  final FirebaseIdentityService _firebaseIdentityService;
  final PushNotificationService _pushNotifications;

  AuthNotifier({
    required AuthRepository repository,
    required SessionManager sessionManager,
    required GoogleAuthService googleAuthService,
    required FacebookAuthService facebookAuthService,
    required FirebaseIdentityService firebaseIdentityService,
    required PushNotificationService pushNotifications,
  })  : _repository = repository,
        _sessionManager = sessionManager,
        _googleAuthService = googleAuthService,
        _facebookAuthService = facebookAuthService,
        _firebaseIdentityService = firebaseIdentityService,
        _pushNotifications = pushNotifications,
        super(const AuthState.initial());

  Future<void> login({
    required String identifier,
    required String password,
    required String verificationToken,
  }) async {
    state = const AuthState.loading();

    // 1. POST /auth/login → tokens sauvegardés
    var (session, failure) = await _repository.login(
      identifier: identifier,
      password: password,
      verificationToken: verificationToken,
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
    if ((session?.user.email.isNotEmpty ?? false) &&
        !(session?.user.emailVerified ?? false)) {
      try {
        await _prepareFirebaseSession();
      } catch (_) {
        // La connexion O'Passage reste valide. L'ecran de verification
        // permettra de retenter Firebase avec un message explicite.
      }
    }
    await _pushNotifications.registerCurrentDevice();
  }

  Future<User> resetPasswordAndLogin({
    required String resetToken,
    required String newPassword,
  }) async {
    state = const AuthState.loading();
    final (session, failure) = await _repository.resetPassword(
      resetToken: resetToken,
      newPassword: newPassword,
    );
    if (failure != null || session == null) {
      final message = failure?.message ?? 'Réinitialisation impossible';
      state = AuthState.failure(message);
      throw Exception(message);
    }

    state = AuthState.authenticated(session.user);
    await _pushNotifications.registerCurrentDevice();
    return session.user;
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

  Future<void> loginWithFacebook() async {
    state = const AuthState.loading();

    try {
      final firebaseIdToken =
          await _facebookAuthService.signInAndGetFirebaseIdToken();
      if (firebaseIdToken == null || firebaseIdToken.isEmpty) {
        state = const AuthState.initial();
        return;
      }

      final (session, failure) = await _repository.loginWithFacebook(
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
    required String pseudonym,
    String? email,
    String? phoneNumber,
    required String password,
    required String role,
    String? referralCode,
    required String verificationToken,
  }) async {
    state = const AuthState.loading();

    final (session, failure) = await _repository.register(
      pseudonym: pseudonym,
      email: email,
      phoneNumber: phoneNumber,
      password: password,
      role: role,
      referralCode: referralCode,
      verificationToken: verificationToken,
    );

    if (failure != null) {
      state = AuthState.failure(failure.message);
      return;
    }

    state = AuthState.authenticated(session!.user);
    if (session.user.email.isNotEmpty && !session.user.emailVerified) {
      try {
        await _prepareFirebaseSession();
        await _firebaseIdentityService.sendEmailVerification(
          session.user.email,
        );
      } catch (_) {
        // L'inscription O'Passage est conservée. L'utilisateur peut relancer
        // l'envoi depuis l'écran de vérification.
      }
    }
    await _pushNotifications.registerCurrentDevice();
  }

  Future<void> confirmFirebaseEmail() async {
    final currentUser = _sessionManager.currentUser;
    if (currentUser == null) return;
    await _runVerificationUpdate(() async {
      await _prepareFirebaseSession();
      final token = await _firebaseIdentityService.verifiedEmailIdToken(
        currentUser.email,
      );
      return _repository.confirmFirebaseEmail(token);
    });
  }

  Future<void> sendVerificationEmail() async {
    final currentUser = _sessionManager.currentUser;
    if (currentUser == null) return;
    state = const AuthState.loading();
    try {
      final updatedUser = await _repository.sendVerificationEmail();
      state = AuthState.authenticated(updatedUser);
    } catch (noraSendError) {
      // Repli conservé pendant la transition : une indisponibilité du
      // transport NoraSend ne doit pas bloquer une inscription en production.
      try {
        await _prepareFirebaseSession();
        await _firebaseIdentityService.sendEmailVerification(currentUser.email);
        state = AuthState.authenticated(currentUser);
      } catch (_) {
        state = AuthState.failure(
          noraSendError.toString().replaceFirst('Exception: ', ''),
        );
      }
    }
  }

  Future<void> confirmFirebasePhone(String firebaseIdToken) async {
    await _runVerificationUpdate(
      () => _repository.confirmFirebasePhone(firebaseIdToken),
    );
  }

  Future<void> sendSmsOtp() async {
    await _runVerificationUpdate(_repository.sendSmsOtp);
  }

  Future<void> verifySmsOtp(String code) async {
    await _runVerificationUpdate(() => _repository.verifySmsOtp(code));
  }

  Future<void> refreshVerificationStatus() async {
    final currentUser = _sessionManager.currentUser;
    if (currentUser != null &&
        currentUser.email.isNotEmpty &&
        !currentUser.emailVerified) {
      try {
        await _prepareFirebaseSession();
        final token = await _firebaseIdentityService.verifiedEmailIdToken(
          currentUser.email,
        );
        await _runVerificationUpdate(
          () => _repository.confirmFirebaseEmail(token),
        );
        return;
      } catch (_) {
        // Le lien n'est peut-etre pas encore ouvert. Le statut backend reste
        // tout de meme actualise pour la verification du telephone.
      }
    }
    await _runVerificationUpdate(_repository.refreshVerificationStatus);
  }

  Future<void> ensureFirebaseSession() => _prepareFirebaseSession();

  Future<void> _prepareFirebaseSession() async {
    final currentUser = _sessionManager.currentUser;
    if (currentUser == null) {
      throw Exception('Session utilisateur introuvable');
    }
    if (currentUser.email.isEmpty) {
      throw Exception('Aucun email associé à ce compte');
    }
    final currentToken = await _firebaseIdentityService.currentIdToken(
      currentUser.email,
    );
    final customToken = await _repository.createFirebaseSession(
      firebaseIdToken: currentToken,
    );
    await _firebaseIdentityService.openSession(customToken);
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
    // Le même token FCM peut être réattribué au compte suivant sur cet
    // appareil. Le désactiver tant que le jeton JWT du compte courant est
    // encore disponible évite les notifications envoyées au mauvais compte.
    try {
      await _pushNotifications
          .unregisterCurrentDevice()
          .timeout(const Duration(seconds: 3));
    } catch (_) {
      // La déconnexion ne doit jamais rester bloquée par le réseau.
    }
    try {
      await _googleAuthService.signOut();
    } catch (_) {
      // La session O'Passage doit rester fermable même si Google est indisponible.
    }
    try {
      await _facebookAuthService.signOut();
    } catch (_) {
      // La session O'Passage doit rester fermable même si Facebook est indisponible.
    }
    try {
      await _firebaseIdentityService.signOut();
    } catch (_) {
      // La déconnexion locale reste prioritaire si Firebase est indisponible.
    }
    await _repository.logout();
    state = const AuthState.unauthenticated();
  }

  void resetError() {
    state = const AuthState.initial();
  }
}
