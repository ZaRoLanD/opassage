import 'package:dio/dio.dart';
import 'package:opassage/core/api/api_exception.dart';
import 'package:opassage/core/auth/session_manager.dart';
import 'package:opassage/core/auth/jwt_token_expiry.dart';

class AuthInterceptor extends Interceptor {
  final Dio _refreshDio;
  final SessionManager _sessionManager;

  Future<String?>? _refreshFuture;

  AuthInterceptor({
    required Dio refreshDio,
    required SessionManager sessionManager,
  })  : _refreshDio = refreshDio,
        _sessionManager = sessionManager;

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

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final statusCode = err.response?.statusCode;

    if (statusCode != 401) {
      handler.next(_toApiException(err));
      return;
    }

    String? newAccessToken;
    try {
      _refreshFuture ??= _refreshAccessToken();
      newAccessToken = await _refreshFuture;
    } on DioException catch (refreshError) {
      if (_isDefinitiveRefreshRejection(refreshError)) {
        await _sessionManager.closeSession();
      }
      // Une coupure réseau, un timeout ou une erreur serveur temporaire ne doit
      // pas déconnecter l'utilisateur. Le prochain appel pourra retenter le
      // rafraîchissement avec le même refresh token.
      handler.next(_toApiException(refreshError));
      return;
    } catch (_) {
      handler.next(_toApiException(err));
      return;
    } finally {
      _refreshFuture = null;
    }

    if (newAccessToken == null) {
      await _sessionManager.closeSession();
      handler.next(_toApiException(err));
      return;
    }

    try {
      final retryOptions = err.requestOptions;
      retryOptions.headers['Authorization'] = 'Bearer $newAccessToken';

      final retryResponse = await _refreshDio.fetch(retryOptions);
      handler.resolve(retryResponse);
    } on DioException catch (retryError) {
      // Le refresh a réussi : un échec de la requête rejouée n'invalide pas la
      // nouvelle session et ne doit pas supprimer ses jetons.
      handler.next(_toApiException(retryError));
    } catch (_) {
      handler.next(_toApiException(err));
    }
  }

  bool _isDefinitiveRefreshRejection(DioException error) {
    final statusCode = error.response?.statusCode;
    return statusCode == 400 || statusCode == 401 || statusCode == 403;
  }

  Future<String?> _refreshAccessToken() async {
    final refreshToken = await _sessionManager.getRefreshToken();
    if (refreshToken == null || isJwtExpired(refreshToken)) return null;

    final refreshResponse = await _refreshDio.post(
      '/auth/refresh',
      data: {'refreshToken': refreshToken},
    );

    final body = refreshResponse.data as Map<String, dynamic>;
    final data = body['data'] as Map<String, dynamic>?;
    final newAccessToken = data?['accessToken'] as String?;
    final newRefreshToken = data?['refreshToken'] as String?;

    if (newAccessToken == null) return null;

    await _sessionManager.saveTokens(
      accessToken: newAccessToken,
      refreshToken: newRefreshToken ?? refreshToken,
    );

    return newAccessToken;
  }

  DioException _toApiException(DioException err) {
    final statusCode = err.response?.statusCode;
    final data = err.response?.data;
    final responseMessage =
        data is Map<String, dynamic> ? data['message'] as String? : null;
    final message = responseMessage ?? err.message ?? 'Erreur reseau';

    return DioException(
      requestOptions: err.requestOptions,
      error: ApiException(statusCode: statusCode, message: message),
      response: err.response,
      type: err.type,
    );
  }
}
