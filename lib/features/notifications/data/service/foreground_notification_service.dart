import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class ForegroundNotificationService {
  ForegroundNotificationService._();

  static const channelId = 'opassage_general_v3';
  static const newOrderChannelId = 'opassage_new_order_v1';
  static const confirmedReservationChannelId =
      'opassage_reservation_confirmed_v1';

  static const _defaultChannel = AndroidNotificationChannel(
    channelId,
    "Notifications O'Passage",
    description: 'Reservations, paiements et informations importantes',
    importance: Importance.defaultImportance,
    playSound: true,
    enableVibration: true,
  );
  static const _newOrderChannel = AndroidNotificationChannel(
    newOrderChannelId,
    'Nouvelles commandes',
    description: 'Nouvelles demandes de réservation reçues par les hôtes',
    importance: Importance.max,
    playSound: true,
    sound: RawResourceAndroidNotificationSound(
      'nouvelle_commande_opassage',
    ),
    enableVibration: true,
  );
  static const _confirmedReservationChannel = AndroidNotificationChannel(
    confirmedReservationChannelId,
    'Réservations confirmées',
    description: 'Acomptes reçus et réservations confirmées pour les hôtes',
    importance: Importance.max,
    playSound: true,
    sound: RawResourceAndroidNotificationSound(
      'reservation_opassage_confirmee',
    ),
    enableVibration: true,
  );

  static final _plugin = FlutterLocalNotificationsPlugin();
  static StreamSubscription<RemoteMessage>? _foregroundSubscription;

  static Future<void> initialize() async {
    if (kIsWeb) return;

    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
    );

    if (defaultTargetPlatform == TargetPlatform.android) {
      final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      await androidPlugin?.createNotificationChannel(_defaultChannel);
      await androidPlugin?.createNotificationChannel(_newOrderChannel);
      await androidPlugin?.createNotificationChannel(
        _confirmedReservationChannel,
      );
    } else if (defaultTargetPlatform == TargetPlatform.iOS) {
      await FirebaseMessaging.instance
          .setForegroundNotificationPresentationOptions(
        alert: true,
        badge: true,
        sound: true,
      );
    }

    await _foregroundSubscription?.cancel();
    _foregroundSubscription = FirebaseMessaging.onMessage.listen(
      _showForegroundNotification,
      onError: (Object error, StackTrace stackTrace) {
        debugPrint('FCM foreground listener failed: $error');
      },
    );
  }

  static Future<bool> requestSystemPermission() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return true;
    }
    return await _plugin
            .resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin>()
            ?.requestNotificationsPermission() ??
        true;
  }

  static Future<void> _showForegroundNotification(
    RemoteMessage message,
  ) async {
    if (defaultTargetPlatform != TargetPlatform.android) return;

    final notification = message.notification;
    final title = notification?.title ?? message.data['title'];
    final body = notification?.body ?? message.data['body'];
    if ((title == null || title.isEmpty) && (body == null || body.isEmpty)) {
      return;
    }

    final type = message.data['type'];
    final channel = _channelFor(type);
    final isPriority = _isHostPriority(type);
    await _plugin.show(
      id: _notificationId(message),
      title: title,
      body: body,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          channel.id,
          channel.name,
          channelDescription: channel.description,
          importance:
              isPriority ? Importance.max : Importance.defaultImportance,
          priority: isPriority ? Priority.max : Priority.defaultPriority,
          visibility: NotificationVisibility.public,
          category: AndroidNotificationCategory.message,
          playSound: true,
          sound: channel.sound,
          enableVibration: true,
        ),
      ),
      payload: message.data['referenceId'],
    );
  }

  static AndroidNotificationChannel _channelFor(String? type) {
    return switch (type) {
      'NEW_RESERVATION' || 'PENDING_RESERVATION_REMINDER' => _newOrderChannel,
      'DEPOSIT_RECEIVED' => _confirmedReservationChannel,
      _ => _defaultChannel,
    };
  }

  static bool _isHostPriority(String? type) =>
      type == 'NEW_RESERVATION' ||
      type == 'PENDING_RESERVATION_REMINDER' ||
      type == 'DEPOSIT_RECEIVED';

  static int _notificationId(RemoteMessage message) {
    final seed = message.messageId ??
        '${message.sentTime?.millisecondsSinceEpoch}-${message.hashCode}';
    return seed.hashCode & 0x7fffffff;
  }
}
