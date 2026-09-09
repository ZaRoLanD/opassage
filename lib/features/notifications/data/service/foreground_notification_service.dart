import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ForegroundNotificationService {
  ForegroundNotificationService._();

  // Les canaux Android sont immuables après leur première création. Ces
  // nouvelles versions évitent de réutiliser d'anciens canaux qui auraient
  // été créés sans son, sans vibration ou désactivés par l'utilisateur.
  static const channelId = 'opassage_general_v4';
  static const newOrderChannelId = 'opassage_new_order_v3';
  static const confirmedReservationChannelId =
      'opassage_reservation_confirmed_v3';
  static const reminderChannelId = 'opassage_reminders_v3';

  static const _defaultChannel = AndroidNotificationChannel(
    channelId,
    "Notifications O'Passage",
    description: 'Reservations, paiements et informations importantes',
    importance: Importance.high,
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
  static const _reminderChannel = AndroidNotificationChannel(
    reminderChannelId,
    'Rappels O\'Passage',
    description: 'Rappels de paiement, de venue et de fin de séjour',
    importance: Importance.high,
    playSound: true,
    sound: RawResourceAndroidNotificationSound(
      'nouvelle_commande_opassage',
    ),
    enableVibration: true,
  );

  static final _plugin = FlutterLocalNotificationsPlugin();
  static StreamSubscription<RemoteMessage>? _foregroundSubscription;
  static bool _pluginInitialized = false;
  static const _handledEventIdsKey = 'handled_fcm_event_ids';
  static const _maxHandledEventIds = 100;
  static const _missedSummaryNotificationId = 1879048191;

  static Future<void> initialize() async {
    if (kIsWeb) return;

    await _initializePluginAndChannels();

    if (defaultTargetPlatform == TargetPlatform.iOS) {
      await FirebaseMessaging.instance
          .setForegroundNotificationPresentationOptions(
        alert: true,
        badge: true,
        sound: true,
      );
    }

    await _foregroundSubscription?.cancel();
    _foregroundSubscription = FirebaseMessaging.onMessage.listen(
      showRemoteMessage,
      onError: (Object error, StackTrace stackTrace) {
        debugPrint('FCM foreground listener failed: $error');
      },
    );
  }

  /// Initialise uniquement ce qui est nécessaire dans l'isolate Android
  /// réveillé par Firebase lorsque l'application est en arrière-plan.
  static Future<void> initializeForBackground() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    await _initializePluginAndChannels();
  }

  static Future<void> _initializePluginAndChannels() async {
    if (_pluginInitialized) return;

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
      await androidPlugin?.createNotificationChannel(_reminderChannel);
    }
    _pluginInitialized = true;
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

  static Future<void> showRemoteMessage(
    RemoteMessage message,
  ) async {
    if (defaultTargetPlatform != TargetPlatform.android) return;
    if (_isExpired(message.data['expiresAtEpochMs'])) {
      debugPrint(
          'Notification FCM expirée ignorée: ${message.data['eventId']}');
      return;
    }
    final eventId = message.data['eventId'];
    if (await _wasAlreadyHandled(eventId)) {
      debugPrint('Notification FCM dupliquée ignorée: $eventId');
      return;
    }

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
    await _rememberHandled(eventId);
  }

  static Future<void> showMissedNotificationsSummary(int count) async {
    if (count <= 0 ||
        kIsWeb ||
        defaultTargetPlatform != TargetPlatform.android) {
      return;
    }
    await _initializePluginAndChannels();
    await _plugin.show(
      id: _missedSummaryNotificationId,
      title: 'Notifications manquées',
      body: count == 1
          ? 'Vous avez une nouvelle notification à consulter.'
          : 'Vous avez $count nouvelles notifications à consulter.',
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          _defaultChannel.id,
          _defaultChannel.name,
          channelDescription: _defaultChannel.description,
          importance: Importance.high,
          priority: Priority.high,
          visibility: NotificationVisibility.public,
          category: AndroidNotificationCategory.message,
          playSound: true,
          enableVibration: true,
        ),
      ),
      payload: 'notifications',
    );
  }

  static bool _isExpired(String? expiresAtEpochMs) {
    final value = int.tryParse(expiresAtEpochMs ?? '');
    return value != null && DateTime.now().millisecondsSinceEpoch >= value;
  }

  static Future<bool> _wasAlreadyHandled(String? eventId) async {
    if (eventId == null || eventId.isEmpty) return false;
    final preferences = await SharedPreferences.getInstance();
    return (preferences.getStringList(_handledEventIdsKey) ?? const [])
        .contains(eventId);
  }

  static Future<void> _rememberHandled(String? eventId) async {
    if (eventId == null || eventId.isEmpty) return;
    final preferences = await SharedPreferences.getInstance();
    final handled = List<String>.from(
      preferences.getStringList(_handledEventIdsKey) ?? const [],
    );
    handled.remove(eventId);
    handled.add(eventId);
    if (handled.length > _maxHandledEventIds) {
      handled.removeRange(0, handled.length - _maxHandledEventIds);
    }
    await preferences.setStringList(_handledEventIdsKey, handled);
  }

  static AndroidNotificationChannel _channelFor(String? type) {
    return switch (type) {
      'NEW_RESERVATION' || 'PENDING_RESERVATION_REMINDER' => _newOrderChannel,
      'DEPOSIT_RECEIVED' => _confirmedReservationChannel,
      'PAYMENT_REMINDER' ||
      'ARRIVAL_CONFIRMATION_REQUIRED' ||
      'CHECKOUT_REMINDER' =>
        _reminderChannel,
      _ => _defaultChannel,
    };
  }

  static bool _isHostPriority(String? type) =>
      type == 'NEW_RESERVATION' ||
      type == 'PENDING_RESERVATION_REMINDER' ||
      type == 'DEPOSIT_RECEIVED' ||
      type == 'PAYMENT_REMINDER' ||
      type == 'ARRIVAL_CONFIRMATION_REQUIRED' ||
      type == 'CHECKOUT_REMINDER';

  static int _notificationId(RemoteMessage message) {
    final seed = message.data['eventId'] ??
        message.messageId ??
        '${message.sentTime?.millisecondsSinceEpoch}-${message.hashCode}';
    return seed.hashCode & 0x7fffffff;
  }
}
