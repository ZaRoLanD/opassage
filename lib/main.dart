import 'dart:async';

import 'package:dio/dio.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:opassage/core/api/dio_provider.dart';
import 'package:opassage/core/config/app_config.dart';
import 'package:opassage/core/router/app_router.dart';
import 'package:opassage/core/theme/app_theme.dart';
import 'package:opassage/features/notifications/data/service/foreground_notification_service.dart';
import 'package:opassage/features/notifications/domain/models/notification_tap.dart';
import 'package:opassage/features/notifications/presentation/utils/host_notification_target.dart';
import 'package:opassage/features/booking/presentation/widgets/arrival_confirmation_gate.dart';
import 'package:opassage/firebase_options.dart';
import 'package:opassage/shared/models/user_role.dart';

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  // Compatibilité avec d'anciens messages ou des messages de données : les
  // alertes actuelles possèdent un payload système et sont affichées
  // directement par Android lorsque l'application est en arrière-plan.
  if (message.notification == null) {
    await ForegroundNotificationService.initializeForBackground();
    await ForegroundNotificationService.showRemoteMessage(message);
  } else {
    await ForegroundNotificationService.markSystemDisplayedMessage(message);
  }
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  AppConfig.validateForCurrentEnvironment();
  unawaited(_wakeBackend());

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);
  await ForegroundNotificationService.initialize();
  await initializeDateFormatting('fr_FR');

  runApp(
    const ProviderScope(
      child: OPassageApp(),
    ),
  );
}

Future<void> _wakeBackend() async {
  final dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 90),
    ),
  );

  try {
    await dio.get<void>(
      '${AppConfig.serverRoot}/actuator/health/liveness',
    );
  } catch (_) {
    // Le vrai appel API affichera une erreur utile si le backend reste absent.
  } finally {
    dio.close(force: true);
  }
}

class OPassageApp extends ConsumerStatefulWidget {
  const OPassageApp({super.key});

  @override
  ConsumerState<OPassageApp> createState() => _OPassageAppState();
}

class _OPassageAppState extends ConsumerState<OPassageApp> {
  late final GoRouter _router;
  StreamSubscription<NotificationTap>? _notificationTapSubscription;
  NotificationTap? _pendingNotificationTap;
  bool _navigationScheduled = false;

  @override
  void initState() {
    super.initState();
    _router = ref.read(routerProvider);
    _router.routeInformationProvider.addListener(_tryOpenPendingNotification);

    final initialTap = ForegroundNotificationService.takePendingTap();
    _notificationTapSubscription =
        ForegroundNotificationService.notificationTaps.listen(
      _queueNotificationTap,
      onError: (Object error, StackTrace stackTrace) {
        debugPrint('Notification navigation listener failed: $error');
      },
    );
    if (initialTap != null) _queueNotificationTap(initialTap);
  }

  void _queueNotificationTap(NotificationTap tap) {
    ForegroundNotificationService.takePendingTap();
    _pendingNotificationTap = tap;
    _tryOpenPendingNotification();
  }

  void _tryOpenPendingNotification() {
    if (_navigationScheduled || _pendingNotificationTap == null) return;

    final user = ref.read(sessionManagerProvider).currentUser;
    if (user == null) return;

    final currentPath = _router.routeInformationProvider.value.uri.path;
    if (currentPath == AppRoutes.splash ||
        currentPath == AppRoutes.biometricUnlock) {
      return;
    }

    _navigationScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _navigationScheduled = false;
      if (!mounted) return;

      final tap = _pendingNotificationTap;
      final currentUser = ref.read(sessionManagerProvider).currentUser;
      if (tap == null || currentUser == null) return;

      _pendingNotificationTap = null;
      _router.go(_routeForNotification(
          tap, currentUser.roles.contains(UserRole.hote)));
    });
  }

  String _routeForNotification(NotificationTap tap, bool isHost) {
    if (tap.openNotifications) return AppRoutes.notifications;

    if (!isHost) {
      if (tap.referenceType == 'RESERVATION' && tap.referenceId != null) {
        return AppRoutes.orderDetailPath(tap.referenceId!);
      }
      return AppRoutes.notifications;
    }

    final target = hostNotificationTargetFromValues(
      type: tap.type,
      referenceType: tap.referenceType,
    );
    final navigationToken = DateTime.now().microsecondsSinceEpoch.toString();
    return switch (target.destination) {
      HostNotificationDestination.reservations => Uri(
          path: AppRoutes.hoteReservationsTab,
          queryParameters: {
            if (target.reservationFilter != null)
              'filter': target.reservationFilter!,
            'notificationTap': navigationToken,
          },
        ).toString(),
      HostNotificationDestination.wallet => Uri(
          path: AppRoutes.hoteWalletTab,
          queryParameters: {
            'notificationTap': navigationToken,
          },
        ).toString(),
      HostNotificationDestination.none => AppRoutes.notifications,
    };
  }

  @override
  void dispose() {
    _router.routeInformationProvider
        .removeListener(_tryOpenPendingNotification);
    unawaited(_notificationTapSubscription?.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: "O'Passage",
      debugShowCheckedModeBanner: false,
      routerConfig: _router,
      builder: (context, child) {
        final mediaQuery = MediaQuery.of(context);
        return MediaQuery(
          data: mediaQuery.copyWith(
            textScaler: AppTextScaler(mediaQuery.textScaler),
          ),
          child: ArrivalConfirmationGate(
            child: child ?? const SizedBox.shrink(),
          ),
        );
      },
      theme: buildAppTheme(),
      locale: const Locale('fr', 'FR'),
      supportedLocales: const [
        Locale('fr', 'FR'),
        Locale('en', 'US'),
      ],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
    );
  }
}
