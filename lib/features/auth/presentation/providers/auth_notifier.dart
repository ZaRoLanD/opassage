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

  Future<void> register({
    required String firstName,
    required String lastName,
    String? email,
    String? phoneNumber,
    required String password,
    required String role,
  }) async {
    state = const AuthState.loading();

    final (session, failure) = await _repository.register(
      firstName: firstName,
      lastName: lastName,
      email: email,
      phoneNumber: phoneNumber,
      password: password,
      role: role,
    );

    if (failure != null) {
      state = AuthState.failure(failure.message);
      return;
    }

    state = AuthState.authenticated(session!.user);
  }

  Future<void> confirmFirebaseEmail() async {
    await _runVerificationUpdate(_repository.confirmFirebaseEmail);
  }

  Future<void> sendWhatsappOtp() async {
    await _runVerificationUpdate(_repository.sendWhatsappOtp);
  }

  Future<void> verifyWhatsappOtp(String code) async {
    await _runVerificationUpdate(() => _repository.verifyWhatsappOtp(code));
  }

  Future<void> refreshVerificationStatus() async {
    await _runVerificationUpdate(_repository.refreshVerificationStatus);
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
    await _repository.logout();
    state = const AuthState.unauthenticated();
  }

  void resetError() {
    state = const AuthState.initial();
  }
}
