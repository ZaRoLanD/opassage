import 'package:dio/dio.dart';
import 'package:opassage/core/api/api_exception.dart';
import 'package:opassage/core/auth/auth_session.dart';
import 'package:opassage/core/auth/session_manager.dart';
import 'package:opassage/features/auth/data/datasource/auth_remote_datasource.dart';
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
      );

      return (session, null);
    } on DioException catch (e) {
      return (null, _mapDioError(e));
    } catch (_) {
      return (null, const UnknownFailure());
    }
  }

  // ── GET /auth/me ─────────────────────────────────

  Future<User> getCurrentUser() async {
    final user = await _datasource.getCurrentUser();
    // Mise à jour du cache mémoire
    _sessionManager.setCurrentUser(user);
    return user;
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
