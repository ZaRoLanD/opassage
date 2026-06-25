import 'package:dio/dio.dart';
import 'package:opassage/core/api/api_exception.dart';
import 'package:opassage/core/auth/session_manager.dart';

/// Intercepteur Dio — deux responsabilités :
///
/// 1. Injecter le Bearer token sur chaque requête
/// 2. Sur 401 : tenter un refresh avec un Dio isolé (sans intercepteur)
///    puis retenter la requête originale avec le nouveau token.
///    Si le refresh échoue → closeSession() → laisser remonter l'erreur
///
/// _refreshDio est une instance Dio SANS intercepteur pour éviter
/// toute boucle infinie lors de l'appel /auth/refresh.
class AuthInterceptor extends Interceptor {
  final Dio _refreshDio; // Dio isolé — refresh uniquement
  final SessionManager _sessionManager;

  bool _isRefreshing = false;

  AuthInterceptor({
    required Dio refreshDio,
    required SessionManager sessionManager,
  })  : _refreshDio = refreshDio,
        _sessionManager = sessionManager;

  // ── 1. Injection du token ────────────────────────

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final token = await _sessionManager.getAccessToken();

    if (token != null) {
      options.headers['Authorization'] = 'Bearer $token';
    }

    handler.next(options);
  }

  // ── 2. Gestion 401 → refresh → retry ────────────

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final statusCode = err.response?.statusCode;

    if (statusCode != 401 || _isRefreshing) {
      handler.next(_toApiException(err));
      return;
    }

    _isRefreshing = true;

    try {
      final refreshToken = await _sessionManager.getRefreshToken();

      if (refreshToken == null) {
        await _sessionManager.closeSession();
        handler.next(_toApiException(err));
        return;
      }

      // Appel refresh via Dio isolé — jamais via le Dio principal
      final refreshResponse = await _refreshDio.post(
        '/auth/refresh',
        data: {'refreshToken': refreshToken},
      );

      final newAccessToken =
          refreshResponse.data['accessToken'] as String?;
      final newRefreshToken =
          refreshResponse.data['refreshToken'] as String?;

      if (newAccessToken == null) {
        await _sessionManager.closeSession();
        handler.next(_toApiException(err));
        return;
      }

      // Sauvegarde — gère la rotation du refresh token si le backend en renvoie un
      await _sessionManager.saveTokens(
        accessToken: newAccessToken,
        refreshToken: newRefreshToken ?? refreshToken,
      );

      // Retry de la requête originale avec le nouveau token
      final retryOptions = err.requestOptions;
      retryOptions.headers['Authorization'] = 'Bearer $newAccessToken';

      final retryResponse = await _refreshDio.fetch(retryOptions);
      handler.resolve(retryResponse);
    } catch (_) {
      await _sessionManager.closeSession();
      handler.next(_toApiException(err));
    } finally {
      _isRefreshing = false;
    }
  }

  // ── Utilitaire ───────────────────────────────────

  DioException _toApiException(DioException err) {
    final statusCode = err.response?.statusCode;
    final message = err.response?.data?['message'] as String? ??
        err.message ??
        'Erreur réseau';

    return DioException(
      requestOptions: err.requestOptions,
      error: ApiException(statusCode: statusCode, message: message),
      response: err.response,
      type: err.type,
    );
  }
}