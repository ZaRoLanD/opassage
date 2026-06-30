import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:opassage/core/api/dio_provider.dart';
import 'package:opassage/core/auth/session_manager.dart';
import 'package:opassage/features/auth/data/datasource/auth_remote_datasource.dart';
import 'package:opassage/features/auth/data/repository/auth_repository.dart';
import 'package:opassage/features/auth/presentation/providers/auth_state.dart';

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

final authNotifierProvider =
    StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier(
    repository: ref.watch(authRepositoryProvider),
    sessionManager: ref.watch(sessionManagerProvider),
  );
});

// ── Notifier ─────────────────────────────────────

class AuthNotifier extends StateNotifier<AuthState> {
  final AuthRepository _repository;
  final SessionManager _sessionManager;

  AuthNotifier({
    required AuthRepository repository,
    required SessionManager sessionManager,
  })  : _repository = repository,
        _sessionManager = sessionManager,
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
  }

  Future<void> logout() async {
    await _repository.logout();
    state = const AuthState.unauthenticated();
  }

  void resetError() {
    state = const AuthState.initial();
  }
}
