import 'package:dio/dio.dart';
import 'package:opassage/core/api/api_exception.dart';
import 'package:opassage/core/auth/auth_session.dart';
import 'package:opassage/core/auth/session_manager.dart';
import 'package:opassage/features/auth/data/datasource/auth_remote_datasource.dart';
import 'package:opassage/features/auth/domain/models/verification_status.dart';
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
  }) async {
    try {
      final response = await _datasource.login(
        identifier: identifier,
        password: password,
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
      return (null, _mapDioError(e));
    } catch (_) {
      return (null, const UnknownFailure());
    }
  }

  Future<(AuthSession?, Failure?)> loginWithGoogle({
    required String firebaseIdToken,
  }) async {
    try {
      final response = await _datasource.loginWithGoogle(
        firebaseIdToken: firebaseIdToken,
      );

      return _openSessionFromAuthResponse(
        response,
        fallbackMessage: 'Connexion Google impossible',
      );
    } on DioException catch (e) {
      return (null, _mapDioError(e));
    } catch (_) {
      return (null, const UnknownFailure());
    }
  }

  Future<(AuthSession?, Failure?)> register({
    required String firstName,
    required String lastName,
    String? email,
    String? phoneNumber,
    required String password,
    required String role,
  }) async {
    try {
      final response = await _datasource.register(
        firstName: firstName,
        lastName: lastName,
        email: email,
        phoneNumber: phoneNumber,
        password: password,
        role: role,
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
      return (null, _mapDioError(e));
    } catch (_) {
      return (null, const UnknownFailure());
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

  Future<User> confirmFirebaseEmail() async {
    final status = await _datasource.confirmFirebaseEmail();
    return _applyVerificationStatus(status);
  }

  Future<User> sendVerificationEmail() async {
    final status = await _datasource.sendVerificationEmail();
    return _applyVerificationStatus(status);
  }

  Future<User> confirmFirebasePhone(String firebaseIdToken) async {
    final status = await _datasource.confirmFirebasePhone(
      firebaseIdToken: firebaseIdToken,
    );
    return _applyVerificationStatus(status);
  }

  Future<User> sendWhatsappOtp() async {
    final status = await _datasource.sendWhatsappOtp();
    return _applyVerificationStatus(status);
  }

  Future<User> verifyWhatsappOtp(String code) async {
    final status = await _datasource.verifyWhatsappOtp(code);
    return _applyVerificationStatus(status);
  }

  Future<User> refreshVerificationStatus() async {
    final status = await _datasource.getVerificationStatus();
    return _applyVerificationStatus(status);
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
    await _datasource.updateProfile(
      fullName: fullName,
      phoneNumber: phoneNumber,
      email: email,
    );
    return getCurrentUser();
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

  Future<void> requestPasswordReset({
    required String identifier,
    required String channel,
  }) {
    return _datasource.requestPasswordReset(
      identifier: identifier,
      channel: channel,
    );
  }

  Future<void> resetPassword({
    required String identifier,
    required String channel,
    required String code,
    String? firebaseIdToken,
    required String newPassword,
  }) {
    return _datasource.resetPassword(
      identifier: identifier,
      channel: channel,
      code: code,
      firebaseIdToken: firebaseIdToken,
      newPassword: newPassword,
    );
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

  // ── Mapping erreurs ──────────────────────────────

  Failure _mapDioError(DioException e) {
    // Erreurs réseau — pas de réponse du serveur
    if (e.type == DioExceptionType.connectionError ||
        e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.receiveTimeout ||
        e.type == DioExceptionType.sendTimeout) {
      return const NetworkFailure();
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
