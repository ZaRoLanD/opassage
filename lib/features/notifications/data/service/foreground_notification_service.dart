import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter/services.dart';
import 'package:opassage/features/notifications/domain/models/notification_tap.dart';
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

  // Le backend de production utilise encore les identifiants v2. Ils doivent
  // rester enregistrés pendant la migration : lorsqu'une notification FCM
  // arrive en arrière-plan, Android choisit directement le canal demandé par
  // le serveur, avant que le code Dart puisse la rediriger vers le canal v3.
  static const _legacyNewOrderChannelId = 'opassage_new_order_v2';
  static const _legacyConfirmedReservationChannelId =
      'opassage_reservation_confirmed_v2';
  static const _legacyReminderChannelId = 'opassage_reminders_v2';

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
  static const _legacyNewOrderChannel = AndroidNotificationChannel(
    _legacyNewOrderChannelId,
    'Nouvelles commandes',
    description: 'Nouvelles demandes de réservation reçues par les hôtes',
    importance: Importance.max,
    playSound: true,
    sound: RawResourceAndroidNotificationSound(
      'nouvelle_commande_opassage',
    ),
    enableVibration: true,
  );
  static const _legacyConfirmedReservationChannel = AndroidNotificationChannel(
    _legacyConfirmedReservationChannelId,
    'Réservations confirmées',
    description: 'Acomptes reçus et réservations confirmées pour les hôtes',
    importance: Importance.max,
    playSound: true,
    sound: RawResourceAndroidNotificationSound(
      'reservation_opassage_confirmee',
    ),
    enableVibration: true,
  );
  static const _legacyReminderChannel = AndroidNotificationChannel(
    _legacyReminderChannelId,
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
  static StreamSubscription<RemoteMessage>? _openedAppSubscription;
  static final _tapController = StreamController<NotificationTap>.broadcast();
  static NotificationTap? _pendingTap;
  static bool _pluginInitialized = false;
  static const _handledEventIdsKey = 'handled_fcm_event_ids';
  static const _maxHandledEventIds = 100;
  static const _missedSummaryNotificationId = 1879048191;

  static Stream<NotificationTap> get notificationTaps => _tapController.stream;

  static NotificationTap? takePendingTap() {
    final tap = _pendingTap;
    _pendingTap = null;
    return tap;
  }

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

    await _openedAppSubscription?.cancel();
    _openedAppSubscription = FirebaseMessaging.onMessageOpenedApp.listen(
      _publishRemoteMessageTap,
      onError: (Object error, StackTrace stackTrace) {
        debugPrint('FCM notification tap listener failed: $error');
      },
    );

    final initialMessage = await FirebaseMessaging.instance.getInitialMessage();
    if (initialMessage != null) {
      _publishRemoteMessageTap(initialMessage);
    }

    final launchDetails = await _plugin.getNotificationAppLaunchDetails();
    if (launchDetails?.didNotificationLaunchApp ?? false) {
      _publishPayloadTap(launchDetails?.notificationResponse?.payload);
    }
  }

  /// Initialise uniquement ce qui est nécessaire dans l'isolate Android
  /// réveillé par Firebase lorsque l'application est en arrière-plan.
  static Future<void> initializeForBackground() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    await _initializePluginAndChannels();
  }

  /// Mémorise une alerte que Firebase/Android a déjà affichée lui-même quand
  /// l'application était en arrière-plan, sans créer une seconde notification.
  static Future<void> markSystemDisplayedMessage(RemoteMessage message) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    await _rememberHandled(message.data['eventId']);
  }

  static Future<void> _initializePluginAndChannels() async {
    if (_pluginInitialized) return;

    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('ic_notification_opassage'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
      onDidReceiveNotificationResponse: (response) {
        _publishPayloadTap(response.payload);
      },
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
      await androidPlugin?.createNotificationChannel(_legacyNewOrderChannel);
      await androidPlugin?.createNotificationChannel(
        _legacyConfirmedReservationChannel,
      );
      await androidPlugin?.createNotificationChannel(_legacyReminderChannel);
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
    final tap = NotificationTap.fromRemoteData(message.data);
    final channel = _channelFor(type);
    final isPriority = _isHostPriority(type);
    final notificationId = _notificationId(message);
    try {
      await _showAndroidNotification(
        id: notificationId,
        title: title,
        body: body,
        channel: channel,
        isPriority: isPriority,
        payload: tap.toPayload(),
      );
    } on PlatformException catch (error) {
      if (error.code != 'invalid_sound') rethrow;
      debugPrint(
        'Son de notification Android indisponible, utilisation du canal '
        'général: $error',
      );
      await _showAndroidNotification(
        id: notificationId,
        title: title,
        body: body,
        channel: _defaultChannel,
        isPriority: isPriority,
        payload: tap.toPayload(),
      );
    }
    await _rememberHandled(eventId);
  }

  static Future<void> _showAndroidNotification({
    required int id,
    required String? title,
    required String? body,
    required AndroidNotificationChannel channel,
    required bool isPriority,
    required String? payload,
  }) async {
    await _plugin.show(
      id: id,
      title: title,
      body: body,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          channel.id,
          channel.name,
          channelDescription: channel.description,
          icon: 'ic_notification_opassage',
          color: const Color(0xFFFFD500),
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
      payload: payload,
    );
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
          icon: 'ic_notification_opassage',
          color: const Color(0xFFFFD500),
          importance: Importance.high,
          priority: Priority.high,
          visibility: NotificationVisibility.public,
          category: AndroidNotificationCategory.message,
          playSound: true,
          enableVibration: true,
        ),
      ),
      payload: NotificationTap.notificationsPayload,
    );
  }

  static Future<void> cancelMissedNotificationsSummary() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    await _plugin.cancel(id: _missedSummaryNotificationId);
  }

  static bool _isExpired(String? expiresAtEpochMs) {
    final value = int.tryParse(expiresAtEpochMs ?? '');
    return value != null && DateTime.now().millisecondsSinceEpoch >= value;
  }

  static void _publishRemoteMessageTap(RemoteMessage message) {
    _publishTap(NotificationTap.fromRemoteData(message.data));
  }

  static void _publishPayloadTap(String? payload) {
    final tap = NotificationTap.fromPayload(payload);
    if (tap != null) _publishTap(tap);
  }

  static void _publishTap(NotificationTap tap) {
    _pendingTap = tap;
    _tapController.add(tap);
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
      'DEPOSIT_RECEIVED' ||
      'PROMO_PAYMENT_RECEIVED' =>
        _confirmedReservationChannel,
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
      type == 'PROMO_PAYMENT_RECEIVED' ||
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
