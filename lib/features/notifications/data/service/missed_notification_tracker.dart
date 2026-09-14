import 'package:opassage/features/notifications/domain/models/app_notification.dart';
import 'package:shared_preferences/shared_preferences.dart';

typedef PreferencesLoader = Future<SharedPreferences> Function();

/// Mémorise sur l'appareil les notifications non lues déjà résumées.
class MissedNotificationTracker {
  static const _signaledIdsKey = 'signaled_missed_notification_ids';
  // Même clé que ForegroundNotificationService : le backend utilise l'ID de
  // la notification persistée comme eventId Firebase.
  static const _handledFcmEventIdsKey = 'handled_fcm_event_ids';
  static const _maxRememberedIds = 500;

  final PreferencesLoader _preferencesLoader;

  MissedNotificationTracker({PreferencesLoader? preferencesLoader})
      : _preferencesLoader = preferencesLoader ?? SharedPreferences.getInstance;

  Future<List<AppNotification>> unseenUnread(
    Iterable<AppNotification> notifications,
  ) async {
    final preferences = await _preferencesLoader();
    final signaledIds =
        (preferences.getStringList(_signaledIdsKey) ?? const <String>[])
            .toSet();
    final handledFcmEventIds =
        (preferences.getStringList(_handledFcmEventIdsKey) ?? const <String>[])
            .toSet();

    return List.unmodifiable(
      notifications.where(
        (notification) =>
            !notification.isRead &&
            !signaledIds.contains(notification.id) &&
            !handledFcmEventIds.contains(notification.id),
      ),
    );
  }

  Future<void> markSignaled(
    Iterable<AppNotification> notifications,
  ) async {
    final preferences = await _preferencesLoader();
    final signaledIds = List<String>.from(
      preferences.getStringList(_signaledIdsKey) ?? const <String>[],
    );

    for (final notification in notifications) {
      signaledIds.remove(notification.id);
      signaledIds.add(notification.id);
    }
    if (signaledIds.length > _maxRememberedIds) {
      signaledIds.removeRange(0, signaledIds.length - _maxRememberedIds);
    }
    await preferences.setStringList(_signaledIdsKey, signaledIds);
  }
}
