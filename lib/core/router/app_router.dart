import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:opassage/core/api/dio_provider.dart';
import 'package:opassage/core/theme/app_theme.dart';
import 'package:opassage/features/auth/presentation/pages/login_page.dart';
import 'package:opassage/features/auth/presentation/providers/auth_notifier.dart';
import 'package:opassage/core/security/biometric_provider.dart';
import 'package:opassage/features/security/biometric_unlock_page.dart';
import 'package:opassage/features/security/biometric_dialog.dart';

abstract class AppRoutes {
  static const splash = '/splash';
  static const biometricUnlock = '/biometric-unlock';
  static const login = '/login';
  static const home = '/';
}

// ── Transitions ───────────────────────────────────

/// Glissement depuis la droite
CustomTransitionPage<T> slideTransition<T>({
  required BuildContext context,
  required GoRouterState state,
  required Widget child,
}) {
  return CustomTransitionPage<T>(
    key: state.pageKey,
    child: child,
    transitionDuration: const Duration(milliseconds: 350),
    reverseTransitionDuration: const Duration(milliseconds: 300),
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final tween = Tween(
        begin: const Offset(1.0, 0.0),
        end: Offset.zero,
      ).chain(CurveTween(curve: Curves.easeOutCubic));

      return SlideTransition(
        position: animation.drive(tween),
        child: child,
      );
    },
  );
}

/// Fondu
CustomTransitionPage<T> fadeTransition<T>({
  required BuildContext context,
  required GoRouterState state,
  required Widget child,
}) {
  return CustomTransitionPage<T>(
    key: state.pageKey,
    child: child,
    transitionDuration: const Duration(milliseconds: 400),
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      return FadeTransition(
        opacity: CurvedAnimation(
          parent: animation,
          curve: Curves.easeIn,
        ),
        child: child,
      );
    },
  );
}

/// Glissement vers le haut (pour Home après login)
CustomTransitionPage<T> slideUpTransition<T>({
  required BuildContext context,
  required GoRouterState state,
  required Widget child,
}) {
  return CustomTransitionPage<T>(
    key: state.pageKey,
    child: child,
    transitionDuration: const Duration(milliseconds: 450),
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final tween = Tween(
        begin: const Offset(0.0, 1.0),
        end: Offset.zero,
      ).chain(CurveTween(curve: Curves.easeOutQuart));

      return SlideTransition(
        position: animation.drive(tween),
        child: FadeTransition(
          opacity: CurvedAnimation(
            parent: animation,
            curve: const Interval(0.0, 0.7),
          ),
          child: child,
        ),
      );
    },
  );
}

// ── Page Home ────────────────────────────────────

class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      BiometricSetupDialog.showIfNeeded(context, ref);
    });
  }

  @override
  Widget build(BuildContext context) {
    final sessionManager = ref.read(sessionManagerProvider);
    final user = sessionManager.currentUser;

    return Scaffold(
      backgroundColor: AppColors.primary,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Logo ─────────────────────────────
              Center(
                child: Image.asset(
                  'assets/images/logo_jaune.png',
                  width: 140,
                  fit: BoxFit.contain,
                ),
              ),
              const SizedBox(height: 32),

              // ── Card infos utilisateur ────────────
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: AppColors.accent.withOpacity(0.3),
                    width: 1,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Mon profil',
                      style: TextStyle(
                        color: AppColors.accent,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 20),
                    if (user != null) ...[
                      _InfoRow(
                        icon: Icons.person_outline,
                        label: 'Prénom',
                        value: user.firstName ?? '—',
                      ),
                      const SizedBox(height: 12),
                      _InfoRow(
                        icon: Icons.badge_outlined,
                        label: 'Nom',
                        value: user.lastName ?? '—',
                      ),
                      const SizedBox(height: 12),
                      _InfoRow(
                        icon: Icons.email_outlined,
                        label: 'Email',
                        value: user.email,
                      ),
                      const SizedBox(height: 12),
                      _InfoRow(
                        icon: Icons.shield_outlined,
                        label: user.roles.length > 1 ? 'Rôles' : 'Rôle',
                        value: user.roles
                            .map((r) => r.name.toUpperCase())
                            .join(', '),
                      ),
                      const SizedBox(height: 12),
                      _InfoRow(
                        icon: user.isVerified
                            ? Icons.verified_outlined
                            : Icons.pending_outlined,
                        label: 'Statut',
                        value: user.isVerified ? 'Vérifié' : 'Non vérifié',
                        valueColor: user.isVerified
                            ? Colors.greenAccent
                            : Colors.orangeAccent,
                      ),
                    ] else
                      const Text(
                        'Chargement...',
                        style: TextStyle(color: AppColors.white),
                      ),
                  ],
                ),
              ),

              const Spacer(),

              // ── Bouton déconnexion ────────────────
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton.icon(
                  onPressed: () async {
                    await ref.read(authNotifierProvider.notifier).logout();
                    if (context.mounted) context.go(AppRoutes.login);
                  },
                  icon: const Icon(Icons.logout, size: 20),
                  label: const Text(
                    'Se déconnecter',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.accent,
                    foregroundColor: AppColors.primary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    elevation: 0,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color? valueColor;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: AppColors.accent, size: 20),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  color: Colors.white.withOpacity(0.6),
                  fontSize: 12,
                  fontWeight: FontWeight.w400,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: TextStyle(
                  color: valueColor ?? AppColors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ── Router Provider ──────────────────────────────

final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: AppRoutes.splash,
    debugLogDiagnostics: false,
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        pageBuilder: (context, state) => fadeTransition(
          context: context,
          state: state,
          child: const SplashPage(),
        ),
      ),
      GoRoute(
        path: AppRoutes.biometricUnlock,
        pageBuilder: (context, state) => fadeTransition(
          context: context,
          state: state,
          child: const BiometricUnlockPage(),
        ),
      ),
      GoRoute(
        path: AppRoutes.login,
        pageBuilder: (context, state) => slideTransition(
          context: context,
          state: state,
          child: const LoginPage(),
        ),
      ),
      GoRoute(
        path: AppRoutes.home,
        pageBuilder: (context, state) => slideUpTransition(
          context: context,
          state: state,
          child: const HomePage(),
        ),
      ),
    ],
  );
});

// ── SplashPage ───────────────────────────────────

class SplashPage extends ConsumerStatefulWidget {
  const SplashPage({super.key});

  @override
  ConsumerState<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends ConsumerState<SplashPage>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  late Animation<double> _fadeAnim;
  late Animation<double> _scaleAnim;

  @override
  void initState() {
    super.initState();

    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
      ),
    );

    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );

    _fadeAnim = CurvedAnimation(
      parent: _animController,
      curve: Curves.easeIn,
    );

    _scaleAnim = Tween<double>(begin: 0.85, end: 1.0).animate(
      CurvedAnimation(
        parent: _animController,
        curve: Curves.easeOutBack,
      ),
    );

    _animController.forward();
    _initialize();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  Future<void> _initialize() async {
    final sessionManager = ref.read(sessionManagerProvider);
    final repository = ref.read(authRepositoryProvider);

    // Délai minimum pour voir l'animation
    await Future.delayed(const Duration(milliseconds: 800));

    if (!mounted) return;

    final hasSession = await sessionManager.hasSession();
    debugPrint('=== SPLASH hasSession = $hasSession');

    if (!hasSession) {
      if (!mounted) return;
      // ignore: use_build_context_synchronously
      context.go(AppRoutes.login);
      return;
    }

    // Tente de restaurer l'utilisateur via GET /auth/me
    try {
      final user = await repository.getCurrentUser();
      sessionManager.setCurrentUser(user);
      if (!mounted) return;

      // Vérifier si biométrie activée
      final biometricService = ref.read(biometricServiceProvider);
      final biometricEnabled = await biometricService.isEnabled();

      if (!mounted) return;

      if (biometricEnabled) {
        // ignore: use_build_context_synchronously
        context.go(AppRoutes.biometricUnlock);
      } else {
        // ignore: use_build_context_synchronously
        context.go(AppRoutes.home);
      }
    } catch (e) {
      if (!mounted) return;
      // ignore: use_build_context_synchronously
      context.go(AppRoutes.login);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.primary,
      body: FadeTransition(
        opacity: _fadeAnim,
        child: ScaleTransition(
          scale: _scaleAnim,
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Image.asset(
                  'assets/images/logo_jaune.png',
                  width: 280,
                  fit: BoxFit.contain,
                ),
                const SizedBox(height: 10),
                const Text(
                  'On tape jahin poto !',
                  style: AppTextStyles.tagline,
                ),
                const SizedBox(height: 60),
                const SizedBox(
                  width: 28,
                  height: 28,
                  child: CircularProgressIndicator(
                    strokeWidth: 3,
                    color: AppColors.accent,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}