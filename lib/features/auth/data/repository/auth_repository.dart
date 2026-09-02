import 'package:dio/dio.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:opassage/core/api/api_exception.dart';
import 'package:opassage/core/auth/auth_session.dart';
import 'package:opassage/core/auth/session_manager.dart';
import 'package:opassage/features/auth/data/datasource/auth_remote_datasource.dart';
import 'package:opassage/features/auth/domain/models/verification_status.dart';
import 'package:opassage/features/auth/domain/models/registration_draft.dart';
import 'package:opassage/features/auth/domain/models/password_reset_challenge.dart';
import 'package:opassage/shared/failures/failures.dart';
import 'package:opassage/shared/models/user.dart';
import 'package:opassage/shared/utils/role_mapper.dart';

class AuthRepository {
  final AuthRemoteDatasource _datasource;
  final SessionManager _sessionManager;

  AuthRepository({
    required AuthRemoteDatasource datasource,
    required SessionManager sessionManager,
  })  : _datasource = datasource,
        _sessionManager = sessionManager;

  // ── Login ────────────────────────────────────────

  Future<(AuthSession?, Failure?)> login({
    required String identifier,
    required String password,
    required String verificationToken,
  }) async {
    try {
      final response = await _datasource.login(
        identifier: identifier,
        password: password,
        verificationToken: verificationToken,
      );

      if (!response.success || response.data == null) {
        return (
          null,
          ApiFailure(
            response.message ?? 'Erreur de connexion',
            errorCode: response.error,
          )
        );
      }

      final dto = response.data!;

      if (dto.accessToken == null || dto.refreshToken == null) {
        return (null, const ApiFailure('Tokens manquants dans la réponse'));
      }

      final roles = RoleMapper.fromList(dto.roles);

      if (roles.isEmpty) {
        return (null, const ApiFailure('Aucun rôle valide reçu du serveur'));
      }

      final user = User(
        id: dto.userId,
        email: dto.email,
        firstName: dto.firstName,
        lastName: dto.lastName,
        phoneNumber: dto.phoneNumber,
        profilePhotoUrl: dto.profilePhotoUrl,
        isVerified: dto.isVerified,
        emailVerified: dto.emailVerified,
        phoneVerified: dto.phoneVerified,
        roles: roles,
      );

      final session = AuthSession(
        user: user,
        accessToken: dto.accessToken!,
        refreshToken: dto.refreshToken!,
      );

      await _sessionManager.openSession(
        accessToken: dto.accessToken!,
        refreshToken: dto.refreshToken!,
        user: user,
        registrationPending: !user.isVerified,
      );

      return (session, null);
    } on DioException catch (e) {
      return (null, await _mapDioError(e));
    } catch (_) {
      return (null, const UnknownFailure());
    }
  }

  Future<RegistrationDraft> startLoginVerification({
    String? email,
    String? phoneNumber,
  }) async {
    try {
      return await _datasource.startLoginVerification(
        email: email,
        phoneNumber: phoneNumber,
      );
    } on DioException catch (error) {
      final failure = await _mapDioError(error);
      throw Exception(failure.message);
    }
  }

  Future<RegistrationDraft> verifyLoginOtp({
    required String challengeId,
    required String code,
  }) async {
    try {
      return await _datasource.verifyLoginOtp(
        challengeId: challengeId,
        code: code,
      );
    } on DioException catch (error) {
      final failure = await _mapDioError(error);
      throw Exception(failure.message);
    }
  }

  bool _isAmbiguousWriteFailure(DioException error) {
    final apiStatus = error.error is ApiException
        ? (error.error as ApiException).statusCode
        : null;
    final statusCode = error.response?.statusCode ?? apiStatus;

    return error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.receiveTimeout ||
        error.type == DioExceptionType.sendTimeout ||
        error.type == DioExceptionType.connectionError ||
        statusCode == 409 ||
        (statusCode != null && statusCode >= 500);
  }

  Future<(AuthSession?, Failure?)?> _recoverRegistration({
    required String identifier,
    required String password,
  }) async {
    if (identifier.isEmpty) return null;

    const retryDelays = [
      Duration.zero,
      Duration(seconds: 1),
      Duration(seconds: 2),
    ];

    for (final delay in retryDelays) {
      if (delay != Duration.zero) await Future<void>.delayed(delay);
      try {
        final response = await _datasource.login(
          identifier: identifier,
          password: password,
          receiveTimeout: const Duration(seconds: 20),
        );
        final result = await _openSessionFromAuthResponse(
          response,
          fallbackMessage: 'Reprise de l’inscription impossible',
        );
        if (result.$1 != null) return result;
        return null;
      } on DioException {
        // Le commit backend peut terminer entre deux tentatives.
      } catch (_) {
        return null;
      }
    }
    return null;
  }

  Future<(AuthSession?, Failure?)> loginWithGoogle({
    required String firebaseIdToken,
  }) async {
    try {
      final response = await _datasource.loginWithGoogle(
        firebaseIdToken: firebaseIdToken,
      );

      return await _openSessionFromAuthResponse(
        response,
        fallbackMessage: 'Connexion Google impossible',
      );
    } on DioException catch (e) {
      return (null, await _mapDioError(e));
    } catch (_) {
      return (null, const UnknownFailure());
    }
  }

  Future<(AuthSession?, Failure?)> loginWithFacebook({
    required String firebaseIdToken,
  }) async {
    try {
      final response = await _datasource.loginWithFacebook(
        firebaseIdToken: firebaseIdToken,
      );

      return await _openSessionFromAuthResponse(
        response,
        fallbackMessage: 'Connexion Facebook impossible',
      );
    } on DioException catch (e) {
      return (null, await _mapDioError(e));
    } catch (_) {
      return (null, const UnknownFailure());
    }
  }

  Future<(AuthSession?, Failure?)> register({
    required String pseudonym,
    String? email,
    String? phoneNumber,
    required String password,
    required String role,
    String? referralCode,
    required String verificationToken,
  }) async {
    try {
      final response = await _datasource.register(
        pseudonym: pseudonym,
        email: email,
        phoneNumber: phoneNumber,
        password: password,
        role: role,
        referralCode: referralCode,
        verificationToken: verificationToken,
      );

      if (!response.success || response.data == null) {
        return (
          null,
          ApiFailure(
            response.message ?? 'Inscription impossible',
            errorCode: response.error,
          )
        );
      }

      final dto = response.data!;
      if (dto.accessToken == null || dto.refreshToken == null) {
        return (null, const ApiFailure('Tokens manquants dans la réponse'));
      }

      final roles = RoleMapper.fromList(dto.roles);
      if (roles.isEmpty) {
        return (null, const ApiFailure('Aucun rôle valide reçu du serveur'));
      }

      final user = User(
        id: dto.userId,
        email: dto.email,
        firstName: dto.firstName,
        lastName: dto.lastName,
        phoneNumber: dto.phoneNumber,
        profilePhotoUrl: dto.profilePhotoUrl,
        isVerified: dto.isVerified,
        emailVerified: dto.emailVerified,
        phoneVerified: dto.phoneVerified,
        roles: roles,
      );

      final session = AuthSession(
        user: user,
        accessToken: dto.accessToken!,
        refreshToken: dto.refreshToken!,
      );

      await _sessionManager.openSession(
        accessToken: dto.accessToken!,
        refreshToken: dto.refreshToken!,
        user: user,
        registrationPending: !user.isVerified,
      );

      return (session, null);
    } on DioException catch (e) {
      if (_isAmbiguousWriteFailure(e)) {
        final identifier = email?.trim().isNotEmpty == true
            ? email!.trim()
            : phoneNumber?.trim() ?? '';
        final recovered = await _recoverRegistration(
          identifier: identifier,
          password: password,
        );
        if (recovered != null) return recovered;
      }
      return (null, await _mapDioError(e));
    } catch (_) {
      return (null, const UnknownFailure());
    }
  }

  Future<RegistrationDraft> startRegistrationVerification({
    String? email,
    String? phoneNumber,
  }) async {
    try {
      return await _datasource.startRegistrationVerification(
        email: email,
        phoneNumber: phoneNumber,
      );
    } on DioException catch (error) {
      final failure = await _mapDioError(error);
      throw Exception(failure.message);
    }
  }

  Future<RegistrationDraft> verifyRegistrationOtp({
    required String challengeId,
    required String code,
  }) async {
    try {
      return await _datasource.verifyRegistrationOtp(
        challengeId: challengeId,
        code: code,
      );
    } on DioException catch (error) {
      final failure = await _mapDioError(error);
      throw Exception(failure.message);
    }
  }

  Future<RegistrationDraft> verifyGoogleRegistration({
    required String firebaseIdToken,
  }) async {
    try {
      return await _datasource.verifyGoogleRegistration(
        firebaseIdToken: firebaseIdToken,
      );
    } on DioException catch (error) {
      final failure = await _mapDioError(error);
      throw Exception(failure.message);
    }
  }

  Future<(AuthSession?, Failure?)> _openSessionFromAuthResponse(
    dynamic response, {
    required String fallbackMessage,
  }) async {
    if (!response.success || response.data == null) {
      return (
        null,
        ApiFailure(
          response.message ?? fallbackMessage,
          errorCode: response.error,
        )
      );
    }

    final dto = response.data!;

    if (dto.accessToken == null || dto.refreshToken == null) {
      return (null, const ApiFailure('Tokens manquants dans la réponse'));
    }

    final roles = RoleMapper.fromList(dto.roles);

    if (roles.isEmpty) {
      return (null, const ApiFailure('Aucun rôle valide reçu du serveur'));
    }

    final user = User(
      id: dto.userId,
      email: dto.email,
      firstName: dto.firstName,
      lastName: dto.lastName,
      phoneNumber: dto.phoneNumber,
      profilePhotoUrl: dto.profilePhotoUrl,
      isVerified: dto.isVerified,
      emailVerified: dto.emailVerified,
      phoneVerified: dto.phoneVerified,
      roles: roles,
    );

    final session = AuthSession(
      user: user,
      accessToken: dto.accessToken!,
      refreshToken: dto.refreshToken!,
    );

    await _sessionManager.openSession(
      accessToken: dto.accessToken!,
      refreshToken: dto.refreshToken!,
      user: user,
      registrationPending: !user.isVerified,
    );

    return (session, null);
  }
  // ── GET /auth/me ─────────────────────────────────

  Future<User> getCurrentUser() async {
    final user = await _datasource.getCurrentUser();
    // Mise à jour du cache mémoire
    _sessionManager.setCurrentUser(user);
    return user;
  }

  Future<String> createFirebaseSession({String? firebaseIdToken}) {
    return _datasource.createFirebaseSession(
      firebaseIdToken: firebaseIdToken,
    );
  }

  Future<User> confirmFirebaseEmail(String firebaseIdToken) async {
    return _runVerificationRequest(
      () => _datasource.confirmFirebaseEmail(
        firebaseIdToken: firebaseIdToken,
      ),
    );
  }

  Future<User> sendVerificationEmail() async {
    return _runVerificationRequest(_datasource.sendVerificationEmail);
  }

  Future<User> confirmFirebasePhone(String firebaseIdToken) async {
    return _runVerificationRequest(
      () => _datasource.confirmFirebasePhone(
        firebaseIdToken: firebaseIdToken,
      ),
    );
  }

  Future<User> sendSmsOtp() async {
    return _runVerificationRequest(_datasource.sendSmsOtp);
  }

  Future<User> verifySmsOtp(String code) async {
    return _runVerificationRequest(() => _datasource.verifySmsOtp(code));
  }

  Future<User> refreshVerificationStatus() async {
    return _runVerificationRequest(_datasource.getVerificationStatus);
  }

  Future<User> _runVerificationRequest(
    Future<VerificationStatus> Function() request,
  ) async {
    try {
      final status = await request();
      return await _applyVerificationStatus(status);
    } on DioException catch (error) {
      final failure = await _mapDioError(error);
      throw Exception(failure.message);
    }
  }

  Future<User?> _recoverProfileUpdate({
    String? email,
    String? phoneNumber,
  }) async {
    const retryDelays = [
      Duration.zero,
      Duration(seconds: 1),
      Duration(seconds: 2),
    ];
    final expectedEmail = email?.trim().toLowerCase();
    final expectedPhone = phoneNumber?.trim();

    for (final delay in retryDelays) {
      if (delay != Duration.zero) await Future<void>.delayed(delay);
      try {
        final user = await _datasource.getCurrentUser(
          receiveTimeout: const Duration(seconds: 20),
        );
        _sessionManager.setCurrentUser(user);
        final emailMatches = expectedEmail == null ||
            user.email.trim().toLowerCase() == expectedEmail;
        final phoneMatches =
            expectedPhone == null || user.phoneNumber?.trim() == expectedPhone;
        if (emailMatches && phoneMatches) return user;
      } on DioException {
        // La mise à jour peut devenir visible entre deux lectures.
      } catch (_) {
        return null;
      }
    }
    return null;
  }

  Future<User> _applyVerificationStatus(VerificationStatus status) async {
    final currentUser = _sessionManager.currentUser;
    if (currentUser == null) {
      throw const AuthFailure();
    }
    final updatedUser = currentUser.copyWith(
      isVerified: status.isVerified,
      emailVerified: status.emailVerified,
      phoneVerified: status.phoneVerified,
    );
    _sessionManager.setCurrentUser(updatedUser);
    if (updatedUser.isVerified) {
      await _sessionManager.completeRegistration();
    }
    return updatedUser;
  }
  // ── Logout ───────────────────────────────────────

  Future<User> uploadProfilePhoto(String filePath) async {
    final profilePhotoUrl = await _datasource.uploadProfilePhoto(filePath);
    final currentUser = _sessionManager.currentUser;

    if (currentUser == null) {
      throw const AuthFailure();
    }

    final updatedUser = currentUser.copyWith(
      profilePhotoUrl: profilePhotoUrl,
    );
    _sessionManager.setCurrentUser(updatedUser);
    return updatedUser;
  }

  // ── Modification profil / mot de passe ───────────

  Future<User> updateProfile({
    required String fullName,
    String? phoneNumber,
    String? email,
  }) async {
    try {
      await _datasource.updateProfile(
        fullName: fullName,
        phoneNumber: phoneNumber,
        email: email,
      );
      return await getCurrentUser();
    } on DioException catch (error) {
      if (_isAmbiguousWriteFailure(error)) {
        final recovered = await _recoverProfileUpdate(
          email: email,
          phoneNumber: phoneNumber,
        );
        if (recovered != null) return recovered;
      }
      final failure = await _mapDioError(error);
      throw Exception(failure.message);
    }
  }

  Future<void> changePassword({
    required String oldPassword,
    required String newPassword,
  }) {
    return _datasource.changePassword(
      oldPassword: oldPassword,
      newPassword: newPassword,
    );
  }

  Future<PasswordResetChallenge> requestPasswordReset({
    required String identifier,
    required String channel,
  }) async {
    try {
      return await _datasource.requestPasswordReset(
        identifier: identifier,
        channel: channel,
      );
    } on DioException catch (error) {
      final failure = await _mapDioError(error);
      throw Exception(failure.message);
    }
  }

  Future<PasswordResetChallenge> verifyPasswordResetCode({
    required String challengeId,
    required String code,
  }) async {
    try {
      return await _datasource.verifyPasswordResetCode(
        challengeId: challengeId,
        code: code,
      );
    } on DioException catch (error) {
      final failure = await _mapDioError(error);
      throw Exception(failure.message);
    }
  }

  Future<(AuthSession?, Failure?)> resetPassword({
    required String resetToken,
    required String newPassword,
  }) async {
    try {
      final response = await _datasource.resetPassword(
        resetToken: resetToken,
        newPassword: newPassword,
      );
      return await _openSessionFromAuthResponse(
        response,
        fallbackMessage: 'Réinitialisation impossible',
      );
    } on DioException catch (error) {
      return (null, await _mapDioError(error));
    } catch (_) {
      return (null, const UnknownFailure());
    }
  }

  Future<void> logout() async {
    try {
      final refreshToken = await _sessionManager.getRefreshToken();
      if (refreshToken != null && refreshToken.isNotEmpty) {
        await _datasource.logout(refreshToken: refreshToken);
      }
    } catch (_) {
      // Session locale fermée même si l'appel réseau échoue
    } finally {
      await _sessionManager.closeSession();
    }
  }

  Future<void> unlockApplication(String password) async {
    try {
      await _datasource.unlockApplication(password);
    } on DioException catch (error) {
      final failure = await _mapDioError(error);
      throw Exception(failure.message);
    }
  }

  // ── Mapping erreurs ──────────────────────────────

  Future<Failure> _mapDioError(DioException e) async {
    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.receiveTimeout ||
        e.type == DioExceptionType.sendTimeout) {
      return const TimeoutFailure();
    }

    if (e.type == DioExceptionType.connectionError) {
      try {
        final connections = await Connectivity().checkConnectivity();
        final isOffline = connections.isEmpty ||
            connections.every((result) => result == ConnectivityResult.none);
        if (isOffline) return const NetworkFailure();
      } catch (_) {
        // En cas d'echec du diagnostic local, l'erreur Dio reste prioritaire.
      }
      return const ServerFailure(
        'Impossible de joindre le serveur O’Passage. Réessaie dans quelques instants.',
      );
    }

    // ApiException enrichie par AuthInterceptor
    if (e.error is ApiException) {
      final apiError = e.error as ApiException;
      switch (apiError.statusCode) {
        case 401:
          return const AuthFailure();
        case 403:
          return const ApiFailure('Accès refusé');
        case 404:
          return const ApiFailure('Ressource introuvable');
        default:
          if (apiError.isServerError) return const ServerFailure();
          return ApiFailure(apiError.message);
      }
    }

    // Fallback sur le status code brut
    final statusCode = e.response?.statusCode;
    if (statusCode == 401) return const AuthFailure();
    if (statusCode != null && statusCode >= 500) return const ServerFailure();

    return const UnknownFailure();
  }
}
