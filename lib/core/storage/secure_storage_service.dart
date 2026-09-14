import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class SecureStorageService {
  static const _accessTokenKey = 'access_token';
  static const _refreshTokenKey = 'refresh_token';
  static const _registrationPendingKey = 'registration_pending';
  static const _pendingOtpFlowKey = 'pending_otp_flow';

  final FlutterSecureStorage _storage;

  SecureStorageService()
      : _storage = const FlutterSecureStorage(
          aOptions: AndroidOptions(
            encryptedSharedPreferences: true,
          ),
          iOptions: IOSOptions(
            accessibility: KeychainAccessibility.first_unlock,
          ),
        );

  // ── Access Token ────────────────────────────────

  Future<void> saveAccessToken(String token) async {
    await _storage.write(key: _accessTokenKey, value: token);
  }

  Future<String?> getAccessToken() async {
    return _storage.read(key: _accessTokenKey);
  }

  Future<void> deleteAccessToken() async {
    await _storage.delete(key: _accessTokenKey);
  }

  // ── Refresh Token ───────────────────────────────

  Future<void> saveRefreshToken(String token) async {
    await _storage.write(key: _refreshTokenKey, value: token);
  }

  Future<String?> getRefreshToken() async {
    return _storage.read(key: _refreshTokenKey);
  }

  Future<void> deleteRefreshToken() async {
    await _storage.delete(key: _refreshTokenKey);
  }

  // ── Session ─────────────────────────────────────

  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    await saveAccessToken(accessToken);
    await saveRefreshToken(refreshToken);
  }

  Future<bool> hasSession() async {
    final accessToken = await getAccessToken();
    if (accessToken != null && accessToken.isNotEmpty) return true;
    final refreshToken = await getRefreshToken();
    return refreshToken != null && refreshToken.isNotEmpty;
  }

  Future<bool> hasRefreshToken() async {
    final token = await getRefreshToken();
    return token != null && token.isNotEmpty;
  }

  Future<void> setRegistrationPending(bool pending) async {
    if (pending) {
      await _storage.write(key: _registrationPendingKey, value: 'true');
    } else {
      await _storage.delete(key: _registrationPendingKey);
    }
  }

  Future<bool> isRegistrationPending() async {
    return await _storage.read(key: _registrationPendingKey) == 'true';
  }

  Future<void> savePendingOtpFlow(String payload) async {
    await _storage.write(key: _pendingOtpFlowKey, value: payload);
  }

  Future<String?> getPendingOtpFlow() {
    return _storage.read(key: _pendingOtpFlowKey);
  }

  Future<void> clearPendingOtpFlow() async {
    await _storage.delete(key: _pendingOtpFlowKey);
  }

  Future<void> clearSession() async {
    await deleteAccessToken();
    await deleteRefreshToken();
    await _storage.delete(key: _registrationPendingKey);
    await clearPendingOtpFlow();
  }
}
