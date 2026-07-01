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
import 'package:opassage/features/home/presentation/pages/home_page.dart';
import 'package:opassage/features/history/presentation/pages/history_page.dart';
import 'package:opassage/features/orders/presentation/pages/orders_page.dart';
import 'package:opassage/features/orders/presentation/pages/order_detail_page.dart';
import 'package:opassage/features/booking/presentation/pages/booking_page.dart';
import 'package:opassage/features/room/domain/models/room_detail.dart';
import 'package:opassage/features/room/presentation/pages/room_detail_page.dart';
import 'package:opassage/features/search/domain/models/map_establishment.dart';
import 'package:opassage/features/search/presentation/pages/search_map_page.dart';
import 'package:opassage/features/search/presentation/pages/establishment_rooms_page.dart';

abstract class AppRoutes {
  static const splash = '/splash';
  static const biometricUnlock = '/biometric-unlock';
  static const search = '/search';
  static const establishmentRooms = '/search/establishment';
  static const roomDetail = '/rooms/:roomId';
  static const booking = '/booking';
  static const history = '/history';
  static const orders = '/orders';
  static const orderDetail = '/orders/:reservationId';
  static const login = '/login';
  static const home = '/';

  static String roomDetailPath(String roomId) => '/rooms/$roomId';
  static String orderDetailPath(String reservationId) =>
      '/orders/$reservationId';
}

// Ã¢â€â‚¬Ã¢â€â‚¬ Transitions Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬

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

/// Glissement vers le haut (pour Home aprÃƒÂ¨s login)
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

// Ã¢â€â‚¬Ã¢â€â‚¬ Router Provider Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬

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
        path: AppRoutes.search,
        pageBuilder: (context, state) => slideTransition(
          context: context,
          state: state,
          child: const SearchMapPage(),
        ),
      ),
      GoRoute(
        path: AppRoutes.establishmentRooms,
        pageBuilder: (context, state) {
          final extra = state.extra;
          return slideTransition(
            context: context,
            state: state,
            child: extra is MapEstablishment
                ? EstablishmentRoomsPage(establishment: extra)
                : const HomePage(),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.roomDetail,
        pageBuilder: (context, state) => slideUpTransition(
          context: context,
          state: state,
          child: RoomDetailPage(
            roomId: state.pathParameters['roomId']!,
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.booking,
        pageBuilder: (context, state) {
          final extra = state.extra;
          return slideUpTransition(
            context: context,
            state: state,
            child: extra is RoomDetail
                ? BookingPage(room: extra)
                : const HomePage(),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.orders,
        pageBuilder: (context, state) => slideTransition(
          context: context,
          state: state,
          child: const OrdersPage(),
        ),
      ),
      GoRoute(
        path: AppRoutes.orderDetail,
        pageBuilder: (context, state) => slideTransition(
          context: context,
          state: state,
          child: OrderDetailPage(
            reservationId: state.pathParameters['reservationId']!,
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.history,
        pageBuilder: (context, state) => slideTransition(
          context: context,
          state: state,
          child: const HistoryPage(),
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

// Ã¢â€â‚¬Ã¢â€â‚¬ SplashPage Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬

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
  String _statusLabel = 'Initialisation...';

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

    // DÃƒÂ©lai minimum pour voir l'animation
    _setStatus('Verification de la session...');
    final hasSession = await sessionManager.hasSession();
    if (!hasSession) {
      if (!mounted) return;
      // ignore: use_build_context_synchronously
      context.go(AppRoutes.login);
      return;
    }

    // Tente de restaurer l'utilisateur via GET /auth/me
    try {
      _setStatus('Connexion a votre espace...');
      final user = await repository.getCurrentUser();
      sessionManager.setCurrentUser(user);
      if (!mounted) return;

      // VÃƒÂ©rifier si biomÃƒÂ©trie activÃƒÂ©e
      _setStatus('Preparation de l\'application...');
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

  void _setStatus(String value) {
    if (!mounted) return;
    setState(() => _statusLabel = value);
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
                  width: 320,
                  fit: BoxFit.contain,
                ),
                const SizedBox(height: 4),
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
                const SizedBox(height: 18),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 180),
                  child: Text(
                    _statusLabel,
                    key: ValueKey(_statusLabel),
                    style: const TextStyle(
                      color: AppColors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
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
