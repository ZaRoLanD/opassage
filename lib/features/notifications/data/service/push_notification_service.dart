import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:opassage/features/notifications/data/repository/notification_repository.dart';
import 'package:opassage/features/notifications/data/service/foreground_notification_service.dart';

class PushNotificationService {
  final NotificationRepository _repository;
  final FirebaseMessaging _messaging;

  StreamSubscription<String>? _tokenRefreshSubscription;
  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;
  bool _registrationPending = false;
  bool _registrationInProgress = false;

  PushNotificationService(
    this._repository, {
    FirebaseMessaging? messaging,
  }) : _messaging = messaging ?? FirebaseMessaging.instance;

  Future<void> registerCurrentDevice() async {
    if (kIsWeb || _registrationInProgress) return;
    _registrationInProgress = true;
    _listenForConnectivityRecovery();

    try {
      if (defaultTargetPlatform == TargetPlatform.android) {
        final granted =
            await ForegroundNotificationService.requestSystemPermission();
        if (!granted) {
          debugPrint('Notifications systeme Android refusees');
        }
      } else {
        await _messaging.requestPermission(
          alert: true,
          badge: true,
          sound: true,
        );
      }

      final token = await _messaging.getToken();
      if (token != null && token.isNotEmpty) {
        await _registerToken(token);
      }

      _tokenRefreshSubscription ??= _messaging.onTokenRefresh.listen(
        (token) async {
          await _registerToken(token);
        },
        onError: (Object error, StackTrace stackTrace) {
          debugPrint('FCM token refresh failed: $error');
        },
      );
    } catch (error, stackTrace) {
      _registrationPending = true;
      debugPrint('FCM registration skipped: $error');
      debugPrintStack(stackTrace: stackTrace);
    } finally {
      _registrationInProgress = false;
    }
  }

  Future<void> _registerToken(String token) async {
    try {
      await _repository.registerDeviceToken(
        token: token,
        platform: _platformName,
      );
      _registrationPending = false;
    } catch (error, stackTrace) {
      _registrationPending = true;
      debugPrint('FCM token registration deferred: $error');
      debugPrintStack(stackTrace: stackTrace);
    }
  }

  void _listenForConnectivityRecovery() {
    _connectivitySubscription ??=
        Connectivity().onConnectivityChanged.listen((results) {
      final online = results.any(
        (result) => result != ConnectivityResult.none,
      );
      if (online && _registrationPending) {
        unawaited(registerCurrentDevice());
      }
    });
  }

  Future<void> unregisterCurrentDevice() async {
    if (kIsWeb) return;

    try {
      final token = await _messaging.getToken();
      if (token == null || token.isEmpty) return;

      await _repository.deactivateDeviceToken(token);
    } catch (error, stackTrace) {
      debugPrint('FCM unregister skipped: $error');
      debugPrintStack(stackTrace: stackTrace);
    }
  }

  Future<void> dispose() async {
    await _tokenRefreshSubscription?.cancel();
    _tokenRefreshSubscription = null;
    await _connectivitySubscription?.cancel();
    _connectivitySubscription = null;
  }

  String get _platformName => switch (defaultTargetPlatform) {
        TargetPlatform.android => 'android',
        TargetPlatform.iOS => 'ios',
        TargetPlatform.macOS => 'macos',
        TargetPlatform.windows => 'windows',
        TargetPlatform.linux => 'linux',
        TargetPlatform.fuchsia => 'fuchsia',
      };
}
