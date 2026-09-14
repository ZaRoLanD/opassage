import 'dart:async';

import 'package:dio/dio.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:opassage/core/config/app_config.dart';
import 'package:opassage/core/router/app_router.dart';
import 'package:opassage/core/theme/app_theme.dart';
import 'package:opassage/features/notifications/data/service/foreground_notification_service.dart';
import 'package:opassage/features/booking/presentation/widgets/arrival_confirmation_gate.dart';
import 'package:opassage/firebase_options.dart';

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
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
  ]);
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

class OPassageApp extends ConsumerWidget {
  const OPassageApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);

    return MaterialApp.router(
      title: "O'Passage",
      debugShowCheckedModeBanner: false,
      routerConfig: router,
      builder: (context, child) => ArrivalConfirmationGate(
        child: child ?? const SizedBox.shrink(),
      ),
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
