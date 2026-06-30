import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:opassage/core/api/auth_interceptor.dart';
import 'package:opassage/core/auth/session_manager.dart';
import 'package:opassage/core/config/app_config.dart';
import 'package:opassage/core/storage/secure_storage_service.dart';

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
      baseUrl: AppConfig.apiBaseUrl,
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
      baseUrl: AppConfig.apiBaseUrl,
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
