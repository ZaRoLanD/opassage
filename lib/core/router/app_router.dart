import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:opassage/core/api/dio_provider.dart';
import 'package:opassage/core/theme/app_theme.dart';
import 'package:opassage/features/auth/presentation/pages/account_verification_page.dart';
import 'package:opassage/features/auth/presentation/pages/forgot_password_page.dart';
import 'package:opassage/features/auth/presentation/pages/login_page.dart';
import 'package:opassage/features/auth/presentation/pages/register_info_page.dart';
import 'package:opassage/features/auth/presentation/pages/register_role_page.dart';
import 'package:opassage/features/auth/presentation/pages/registration_contact_page.dart';
import 'package:opassage/features/auth/domain/models/registration_draft.dart';
import 'package:opassage/features/auth/presentation/providers/auth_notifier.dart';
import 'package:opassage/features/notifications/presentation/providers/notification_providers.dart';
import 'package:opassage/features/security/biometric_unlock_page.dart';
import 'package:opassage/features/home/presentation/pages/home_page.dart';
import 'package:opassage/core/widgets/coming_soon_page.dart';
import 'package:opassage/features/history/presentation/pages/history_page.dart';
import 'package:opassage/features/history/presentation/pages/history_detail_page.dart';
import 'package:opassage/features/orders/presentation/pages/orders_page.dart';
import 'package:opassage/features/orders/presentation/pages/order_detail_page.dart';
import 'package:opassage/features/profile/presentation/pages/profile_page.dart';
import 'package:opassage/features/favorites/presentation/pages/favorites_page.dart';
import 'package:opassage/features/reviews/domain/models/review.dart';
import 'package:opassage/features/reviews/presentation/pages/rate_stay_page.dart';
import 'package:opassage/features/promocodes/presentation/pages/promo_codes_page.dart';
import 'package:opassage/features/account_settings/presentation/pages/account_settings_page.dart';
import 'package:opassage/features/account_settings/presentation/pages/edit_profile_page.dart';
import 'package:opassage/features/account_settings/presentation/pages/change_password_page.dart';
import 'package:opassage/features/account_settings/presentation/pages/rate_app_page.dart';
import 'package:opassage/features/account_settings/presentation/pages/contact_us_page.dart';
import 'package:opassage/features/booking/presentation/pages/booking_page.dart';
import 'package:opassage/features/booking/presentation/pages/deposit_payment_page.dart';
import 'package:opassage/features/booking/presentation/pages/final_payment_page.dart';
import 'package:opassage/features/profile/presentation/pages/premium_page.dart';
import 'package:opassage/features/booking/domain/models/arrival_confirmation.dart';
import 'package:opassage/features/booking/domain/models/reservation.dart';
import 'package:opassage/features/room/domain/models/room_detail.dart';
import 'package:opassage/features/room/presentation/pages/room_detail_page.dart';
import 'package:opassage/features/search/domain/models/map_establishment.dart';
import 'package:opassage/features/search/domain/models/pricing_filter.dart';
import 'package:opassage/features/search/presentation/pages/search_page.dart';
import 'package:opassage/features/search/presentation/pages/search_map_page.dart';
import 'package:opassage/features/search/presentation/pages/establishment_rooms_page.dart';
import 'package:opassage/features/establishments/presentation/pages/location_picker_page.dart';
import 'package:opassage/features/legal/presentation/pages/legal_page.dart';
import 'package:opassage/features/support/presentation/pages/support_questions_page.dart';
import 'package:opassage/features/notifications/presentation/pages/notifications_page.dart';
import 'package:opassage/shared/models/user.dart';
import 'package:opassage/shared/models/user_role.dart';
import 'package:opassage/features/hote/presentation/pages/hote_shell_page.dart';
import 'package:opassage/features/hote/presentation/pages/hote_profile_menu_page.dart';
import 'package:opassage/features/hote/presentation/pages/qr_scanner_page.dart';
import 'package:opassage/features/hote/presentation/pages/hote_rooms_page.dart';
import 'package:opassage/features/hote/presentation/pages/hote_sponsorship_page.dart';
import 'package:opassage/features/hote/presentation/pages/hote_establishments_page.dart';
import 'package:opassage/features/hote/presentation/pages/hote_add_establishment_page.dart';
import 'package:opassage/features/hote/presentation/pages/hote_add_room_page.dart';
import 'package:opassage/features/hote/presentation/pages/hote_edit_room_page.dart';
import 'package:opassage/features/hote/presentation/pages/hote_establishment_detail_page.dart';
import 'package:opassage/features/hote/presentation/pages/hote_help_account_page.dart';
import 'package:opassage/features/hote/presentation/pages/hote_reservation_detail_page.dart';
import 'package:opassage/features/hote/presentation/pages/hote_withdrawal_request_page.dart';
import 'package:opassage/features/hote/domain/models/host_models.dart';

/// Retour arrière sûr : pop la pile de navigation si possible (cas
/// normal quand la page a été ouverte via push), sinon
/// retombe sur une route de secours (cas où la page a été ouverte
/// via go(), ex. bottom nav ou lien direct, sans quoi le bouton retour
/// matériel quitterait l'application faute de pile à dépiler).
extension AppNavigation on BuildContext {
  void goBack(String fallbackRoute) {
    if (canPop()) {
      pop();
    } else {
      go(fallbackRoute);
    }
  }
}

/// Route d'accueil selon le rôle : un hôte arrive sur son espace
/// dédié, tout le monde ailleurs (opasseur, admin) garde la home
/// classique. Utilisé par le login, le splash, la vérification de
/// compte et le déverrouillage biométrique.
String homeRouteFor(User? user) =>
    (user?.roles.contains(UserRole.hote) ?? false)
        ? AppRoutes.hoteHome
        : AppRoutes.home;

abstract class AppRoutes {
  static const splash = '/splash';
  static const biometricUnlock = '/biometric-unlock';
  static const search = '/search';
  static const searchMap = '/search/map';
  static const establishmentRooms = '/search/establishment';
  static const locationPicker = '/establishments/location-picker';
  static const legal = '/legal';
  static const roomDetail = '/rooms/:roomId';
  static const booking = '/booking';
  static const depositPayment = '/payment/deposit';
  static const finalPayment = '/payment/final';
  static const history = '/history';
  static const historyDetail = '/history/:reservationId';
  static const orders = '/orders';
  static const orderDetail = '/orders/:reservationId';
  static const profile = '/profile';
  static const premium = '/premium';
  static const favorites = '/favorites';
  static const rateStay = '/reviews/rate-stay';
  static const promoCodes = '/promo-codes';
  static const accountSettings = '/account-settings';
  static const editProfile = '/account-settings/profile';
  static const changePassword = '/account-settings/password';
  static const rateApp = '/account-settings/rate';
  static const contactUs = '/account-settings/contact';
  static const supportQuestions = '/account-settings/contact/questions';
  static const notifications = '/notifications';
  static const login = '/login';
  static const forgotPassword = '/forgot-password';
  static const registerRole = '/register/role';
  static const register = '/register';
  static const accountVerification = '/account-verification';
  static const home = '/';
  static const comingSoon = '/bientot-disponible';
  static const hoteHome = '/hote';
  static const hoteMenu = '/hote/profil';
  static const hoteHelpAccount = '/hote/aide-compte';
  static const hoteScanner = '/hote/scanner';
  static const hoteRooms = '/hote/espaces';
  static const hoteRoomDetail = '/hote/espaces/chambres/:roomId';
  static const hoteEditRoom = '/hote/espaces/chambres/:roomId/modifier';
  static const hoteEstablishments = '/hote/etablissements';
  static const hoteEstablishmentDetail = '/hote/espaces/detail';
  static const hoteAddEstablishment = '/hote/espaces/nouveau';
  static const hoteAddRoom = '/hote/espaces/chambre/nouvelle';
  static const hoteAddRequiredRoom =
      '/hote/espaces/chambre/nouvelle?premierHebergementObligatoire=true';
  static const hoteReservationsTab = '/hote/reservations';
  static String hoteReservationsFilteredPath(String filter) =>
      '/hote/reservations?filter=${Uri.encodeQueryComponent(filter)}';
  static String hoteReservationsNotificationPath(String? filter) => Uri(
        path: hoteReservationsTab,
        queryParameters: {
          if (filter != null) 'filter': filter,
          'notificationTap': DateTime.now().microsecondsSinceEpoch.toString(),
        },
      ).toString();
  static const hoteReservationDetail = '/hote/reservations/detail';
  static const hoteWalletTab = '/hote/wallet';
  static String hoteWalletNotificationPath() => Uri(
        path: hoteWalletTab,
        queryParameters: {
          'notificationTap': DateTime.now().microsecondsSinceEpoch.toString(),
        },
      ).toString();
  static const hoteProfileTab = '/hote?tab=4';
  static const hoteWithdrawalRequest = '/hote/wallet/retrait';
  static const hoteSponsorship = '/hote/sponsoring';

  static String roomDetailPath(String roomId) => '/rooms/$roomId';
  static String hoteRoomDetailPath(String roomId) =>
      '/hote/espaces/chambres/$roomId';
  static String hoteEditRoomPath(String roomId) =>
      '/hote/espaces/chambres/$roomId/modifier';
  static String ordersFilteredPath(String status) => '/orders?status=$status';
  static String orderDetailPath(String reservationId) =>
      '/orders/$reservationId';
  static String historyDetailPath(String reservationId) =>
      '/history/$reservationId';
}

// Transitions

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

String? _roleRedirect(Ref ref, GoRouterState state) {
  final user = ref.read(sessionManagerProvider).currentUser;
  if (user == null) return null;

  final path = state.uri.path;
  final isHost = user.roles.contains(UserRole.hote);

  if (path == AppRoutes.profile && isHost) {
    return AppRoutes.hoteProfileTab;
  }

  if (_isHostRoute(path) && !isHost) {
    return AppRoutes.home;
  }

  if (_isOpasseurRoute(path) && isHost) {
    return AppRoutes.hoteHome;
  }

  return null;
}

bool _isHostRoute(String path) {
  return path == AppRoutes.hoteHome || path.startsWith('/hote/');
}

bool _isOpasseurRoute(String path) {
  return path == AppRoutes.home ||
      path == AppRoutes.search ||
      path == AppRoutes.searchMap ||
      path == AppRoutes.establishmentRooms ||
      path == AppRoutes.roomDetail ||
      path.startsWith('/rooms/') ||
      path == AppRoutes.booking ||
      path == AppRoutes.depositPayment ||
      path == AppRoutes.finalPayment ||
      path == AppRoutes.orders ||
      path.startsWith('/orders/') ||
      path == AppRoutes.history ||
      path.startsWith('/history/') ||
      path == AppRoutes.favorites ||
      path == AppRoutes.premium ||
      path == AppRoutes.promoCodes;
}

// Router Provider

final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: AppRoutes.splash,
    debugLogDiagnostics: false,
    redirect: (context, state) => _roleRedirect(ref, state),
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
          child: SearchPage(
            initialType: state.extra is String ? state.extra as String : null,
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.searchMap,
        pageBuilder: (context, state) => slideTransition(
          context: context,
          state: state,
          child: SearchMapPage(
            title: state.extra is String
                ? state.extra as String
                : 'Résultats de recherche',
          ),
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
        path: AppRoutes.locationPicker,
        pageBuilder: (context, state) => slideUpTransition(
          context: context,
          state: state,
          child: const LocationPickerPage(),
        ),
      ),
      GoRoute(
        path: AppRoutes.legal,
        pageBuilder: (context, state) {
          final extra = state.extra;
          return slideTransition(
            context: context,
            state: state,
            child: LegalPage(
              initialSection:
                  extra is LegalSection ? extra : LegalSection.terms,
            ),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.roomDetail,
        pageBuilder: (context, state) {
          final pricingFilter = state.extra is PricingFilter
              ? state.extra as PricingFilter
              : null;
          return slideUpTransition(
            context: context,
            state: state,
            child: RoomDetailPage(
              roomId: state.pathParameters['roomId']!,
              pricingTypes: pricingFilter?.types ?? const [],
            ),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.booking,
        pageBuilder: (context, state) {
          final extra = state.extra;
          return slideUpTransition(
            context: context,
            state: state,
            child: extra is BookingPageArguments
                ? BookingPage(
                    room: extra.room,
                    pricingTypes: extra.pricingTypes,
                  )
                : extra is RoomDetail
                    ? BookingPage(room: extra)
                    : const HomePage(),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.depositPayment,
        pageBuilder: (context, state) {
          final extra = state.extra;
          return slideUpTransition(
            context: context,
            state: state,
            child: extra is Reservation
                ? DepositPaymentPage(reservation: extra)
                : const HomePage(),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.premium,
        pageBuilder: (context, state) => slideTransition(
          context: context,
          state: state,
          child: const PremiumPage(),
        ),
      ),
      GoRoute(
        path: AppRoutes.finalPayment,
        pageBuilder: (context, state) {
          final extra = state.extra;
          return slideUpTransition(
            context: context,
            state: state,
            child: extra is ArrivalConfirmation
                ? FinalPaymentPage(confirmation: extra)
                : const HomePage(),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.orders,
        pageBuilder: (context, state) => slideTransition(
          context: context,
          state: state,
          child: OrdersPage(
            initialStatus: state.uri.queryParameters['status'],
          ),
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
        path: AppRoutes.profile,
        pageBuilder: (context, state) => slideTransition(
          context: context,
          state: state,
          child: const ProfilePage(),
        ),
      ),
      GoRoute(
        path: AppRoutes.comingSoon,
        pageBuilder: (context, state) => slideTransition(
          context: context,
          state: state,
          child: ComingSoonPage(
            title: state.extra is String
                ? state.extra! as String
                : 'Fonctionnalité',
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.favorites,
        pageBuilder: (context, state) => slideTransition(
          context: context,
          state: state,
          child: const FavoritesPage(),
        ),
      ),
      GoRoute(
        path: AppRoutes.rateStay,
        pageBuilder: (context, state) => slideTransition(
          context: context,
          state: state,
          child: RateStayPage(pending: state.extra as PendingReview),
        ),
      ),
      GoRoute(
        path: AppRoutes.promoCodes,
        pageBuilder: (context, state) => slideTransition(
          context: context,
          state: state,
          child: const PromoCodesPage(),
        ),
      ),
      GoRoute(
        path: AppRoutes.accountSettings,
        pageBuilder: (context, state) => slideTransition(
          context: context,
          state: state,
          child: const AccountSettingsPage(),
        ),
      ),
      GoRoute(
        path: AppRoutes.editProfile,
        pageBuilder: (context, state) => slideTransition(
          context: context,
          state: state,
          child: const EditProfilePage(),
        ),
      ),
      GoRoute(
        path: AppRoutes.changePassword,
        pageBuilder: (context, state) => slideTransition(
          context: context,
          state: state,
          child: const ChangePasswordPage(),
        ),
      ),
      GoRoute(
        path: AppRoutes.rateApp,
        pageBuilder: (context, state) => slideTransition(
          context: context,
          state: state,
          child: const RateAppPage(),
        ),
      ),
      GoRoute(
        path: AppRoutes.contactUs,
        pageBuilder: (context, state) => slideTransition(
          context: context,
          state: state,
          child: const ContactUsPage(),
        ),
      ),
      GoRoute(
        path: AppRoutes.supportQuestions,
        pageBuilder: (context, state) => slideTransition(
          context: context,
          state: state,
          child: const SupportQuestionsPage(),
        ),
      ),
      GoRoute(
        path: AppRoutes.notifications,
        pageBuilder: (context, state) => slideTransition(
          context: context,
          state: state,
          child: const NotificationsPage(),
        ),
      ),
      GoRoute(
        path: AppRoutes.historyDetail,
        pageBuilder: (context, state) => slideTransition(
          context: context,
          state: state,
          child: HistoryDetailPage(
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
        pageBuilder: (context, state) {
          final draft = state.extra;
          return slideTransition(
            context: context,
            state: state,
            child: LoginPage(
              verifiedContact: draft is RegistrationDraft ? draft : null,
            ),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.forgotPassword,
        pageBuilder: (context, state) => slideTransition(
          context: context,
          state: state,
          child: const ForgotPasswordPage(),
        ),
      ),
      GoRoute(
        path: AppRoutes.registerRole,
        pageBuilder: (context, state) {
          final draft = state.extra;
          return slideTransition(
            context: context,
            state: state,
            child: draft is RegistrationDraft && draft.isVerified
                ? RegisterRolePage(draft: draft)
                : const RegistrationContactPage(),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.register,
        pageBuilder: (context, state) {
          final details = state.extra;
          return slideTransition(
            context: context,
            state: state,
            child: details is RegistrationDetails
                ? RegisterInfoPage(details: details)
                : const RegistrationContactPage(),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.accountVerification,
        pageBuilder: (context, state) {
          final draft = state.extra;
          return slideTransition(
            context: context,
            state: state,
            child: AccountVerificationPage(
              registrationDraft: draft is RegistrationDraft ? draft : null,
            ),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.home,
        pageBuilder: (context, state) => slideUpTransition(
          context: context,
          state: state,
          child: const HomePage(),
        ),
      ),
      GoRoute(
        path: AppRoutes.hoteHome,
        pageBuilder: (context, state) {
          final tab = int.tryParse(state.uri.queryParameters['tab'] ?? '') ?? 0;
          final filter = state.uri.queryParameters['filter'];
          return slideUpTransition(
            context: context,
            state: state,
            child: HoteShellPage(initialIndex: tab, initialFilter: filter),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.hoteReservationsTab,
        pageBuilder: (context, state) => slideUpTransition(
          context: context,
          state: state,
          child: HoteShellPage(
            initialIndex: 1,
            initialFilter: state.uri.queryParameters['filter'],
            navigationToken: state.uri.queryParameters['notificationTap'],
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.hoteWalletTab,
        pageBuilder: (context, state) => slideUpTransition(
          context: context,
          state: state,
          child: HoteShellPage(
            initialIndex: 3,
            navigationToken: state.uri.queryParameters['notificationTap'],
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.hoteMenu,
        pageBuilder: (context, state) => slideTransition(
          context: context,
          state: state,
          child: const HoteProfileMenuPage(),
        ),
      ),
      GoRoute(
        path: AppRoutes.hoteSponsorship,
        pageBuilder: (context, state) => slideTransition(
          context: context,
          state: state,
          child: const HoteSponsorshipPage(),
        ),
      ),
      GoRoute(
        path: AppRoutes.hoteWithdrawalRequest,
        pageBuilder: (context, state) => slideTransition(
          context: context,
          state: state,
          child: const HoteWithdrawalRequestPage(),
        ),
      ),
      GoRoute(
        path: AppRoutes.hoteHelpAccount,
        pageBuilder: (context, state) => slideTransition(
          context: context,
          state: state,
          child: const HoteHelpAccountPage(),
        ),
      ),
      GoRoute(
        path: AppRoutes.hoteAddEstablishment,
        pageBuilder: (context, state) => slideTransition(
          context: context,
          state: state,
          child: const HoteAddEstablishmentPage(),
        ),
      ),
      GoRoute(
        path: AppRoutes.hoteRooms,
        pageBuilder: (context, state) => slideTransition(
          context: context,
          state: state,
          child: const HoteRoomsPage(),
        ),
      ),
      GoRoute(
        path: AppRoutes.hoteRoomDetail,
        pageBuilder: (context, state) => slideTransition(
          context: context,
          state: state,
          child: RoomDetailPage(
            roomId: state.pathParameters['roomId']!,
            hostView: true,
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.hoteEditRoom,
        pageBuilder: (context, state) => slideTransition(
          context: context,
          state: state,
          child: HoteEditRoomPage(
            roomId: state.pathParameters['roomId']!,
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.hoteEstablishments,
        pageBuilder: (context, state) => slideTransition(
          context: context,
          state: state,
          child: const HoteEstablishmentsPage(),
        ),
      ),
      GoRoute(
        path: AppRoutes.hoteEstablishmentDetail,
        pageBuilder: (context, state) => slideTransition(
          context: context,
          state: state,
          child: HoteEstablishmentDetailPage(
            establishment: state.extra as HostEstablishment?,
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.hoteAddRoom,
        pageBuilder: (context, state) => slideTransition(
          context: context,
          state: state,
          child: HoteAddRoomPage(
            establishment: state.extra as HostEstablishment?,
            returnAfterCreation:
                state.uri.queryParameters['premierHebergementObligatoire'] ==
                    'true',
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.hoteReservationDetail,
        pageBuilder: (context, state) => slideTransition(
          context: context,
          state: state,
          child: HoteReservationDetailPage(
            reservation: state.extra as HostReservation?,
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.hoteScanner,
        pageBuilder: (context, state) => slideTransition(
          context: context,
          state: state,
          child: const QrScannerPage(),
        ),
      ),
    ],
  );
});

// SplashPage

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
  bool _sessionRetryAvailable = false;
  bool _checkingSession = false;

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
    if (_checkingSession) return;
    if (mounted) {
      setState(() {
        _checkingSession = true;
        _sessionRetryAvailable = false;
      });
    }
    final sessionManager = ref.read(sessionManagerProvider);
    final repository = ref.read(authRepositoryProvider);

    final pendingOtp = await ref.read(pendingOtpServiceProvider).restore();
    if (pendingOtp != null) {
      if (!mounted) return;
      if (!pendingOtp.isVerified) {
        context.go(AppRoutes.accountVerification, extra: pendingOtp);
      } else if (pendingOtp.purpose == 'LOGIN') {
        context.go(AppRoutes.login, extra: pendingOtp);
      } else {
        context.go(AppRoutes.registerRole, extra: pendingOtp);
      }
      return;
    }

    if (await sessionManager.isRegistrationPending()) {
      await sessionManager.closeSession();
      if (!mounted) return;
      context.go(AppRoutes.login);
      return;
    }

    // Délai minimum pour voir l'animation
    _setStatus('Vérification de la session...');
    final hasSession = await sessionManager.hasSession();
    if (!hasSession) {
      if (!mounted) return;
      // ignore: use_build_context_synchronously
      context.go(AppRoutes.login);
      return;
    }

    // Tente de restaurer l'utilisateur via GET /auth/me
    try {
      _setStatus('Connexion à votre espace...');
      final user = await repository.getCurrentUser();
      sessionManager.setCurrentUser(user);
      await ref.read(pushNotificationServiceProvider).registerCurrentDevice();
      if (!mounted) return;

      // Une inscription inachevee ne restaure pas une session persistante.
      // L'utilisateur revient a la connexion et peut reprendre la verification
      // volontairement, sans rester bloque sur cet ecran au demarrage.
      if (!user.isVerified) {
        await sessionManager.closeSession();
        if (!mounted) return;
        // ignore: use_build_context_synchronously
        context.go(AppRoutes.login);
        return;
      }

      // Vérifier si biométrie activée
      _setStatus('Préparation de l\'application...');
      if (!mounted) return;
      // Toute session restaurée doit être déverrouillée. Le mot de passe du
      // compte et le verrouillage du téléphone sont les deux options.
      // ignore: use_build_context_synchronously
      context.go(AppRoutes.biometricUnlock);
    } catch (e) {
      if (!mounted) return;
      final stillHasSession = await sessionManager.hasSession();
      if (!mounted) return;
      if (!stillHasSession) {
        // Le serveur a refusé le refresh token : une reconnexion est requise.
        // ignore: use_build_context_synchronously
        context.go(AppRoutes.login);
        return;
      }
      // Une erreur réseau ou serveur temporaire ne doit pas pousser l'utilisateur
      // vers un nouveau parcours OTP alors que ses jetons sont toujours présents.
      setState(() {
        _checkingSession = false;
        _sessionRetryAvailable = true;
        _statusLabel =
            'Connexion momentanément indisponible. Ta session est conservée.';
      });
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
                  'assets/images/small_logo.png',
                  width: 320,
                  fit: BoxFit.contain,
                ),
                const SizedBox(height: 4),
                const Text(
                  'On tape jahin poto !',
                  style: AppTextStyles.tagline,
                ),
                const SizedBox(height: 60),
                if (!_sessionRetryAvailable)
                  const SizedBox(
                    width: 28,
                    height: 28,
                    child: CircularProgressIndicator(
                      strokeWidth: 3,
                      color: AppColors.accent,
                    ),
                  )
                else
                  FilledButton.icon(
                    onPressed: _checkingSession ? null : _initialize,
                    icon: const Icon(Icons.refresh_rounded),
                    label: const Text('Réessayer'),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.accent,
                      foregroundColor: AppColors.primary,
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
