import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:opassage/core/api/auth_interceptor.dart';
import 'package:opassage/core/auth/session_manager.dart';
import 'package:opassage/core/storage/secure_storage_service.dart';

// ── Helpers ──────────────────────────────────────

String _baseUrl() {
  if (!dotenv.isInitialized) {
    debugPrint('⚠️ dotenv non initialisé — fallback utilisé');
    return _defaultUrl();
  }
  return dotenv.env['API_BASE_URL'] ?? _defaultUrl();
}

String _defaultUrl() {
  // Téléphone physique WiFi → IP du PC
  // Émulateur Android → remplacer par 10.0.2.2
  return kDebugMode
      ? 'http://192.168.1.2:8080/api'
      : 'https://api.opassage.com/api';
}

// ── Providers ────────────────────────────────────

final secureStorageProvider = Provider<SecureStorageService>((ref) {
  return SecureStorageService();
});

final sessionManagerProvider = Provider<SessionManager>((ref) {
  final storage = ref.watch(secureStorageProvider);
  return SessionManager(storage);
});

// Dio isolé — refresh token uniquement, jamais d'intercepteur
final baseDioProvider = Provider<Dio>((ref) {
  return Dio(
    BaseOptions(
      baseUrl: _baseUrl(),
      connectTimeout: const Duration(seconds: 30),
      receiveTimeout: const Duration(seconds: 30),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
    ),
  );
});

// Dio principal avec AuthInterceptor
final dioProvider = Provider<Dio>((ref) {
  final sessionManager = ref.watch(sessionManagerProvider);

  final dio = Dio(
    BaseOptions(
      baseUrl: _baseUrl(),
      connectTimeout: const Duration(seconds: 30),
      receiveTimeout: const Duration(seconds: 30),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
    ),
  );

  dio.interceptors.add(
    AuthInterceptor(
      refreshDio: ref.read(baseDioProvider),
      sessionManager: sessionManager,
    ),
  );

  return dio;
});