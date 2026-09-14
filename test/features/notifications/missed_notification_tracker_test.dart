import 'package:flutter_test/flutter_test.dart';
import 'package:opassage/features/notifications/data/service/missed_notification_tracker.dart';
import 'package:opassage/features/notifications/domain/models/app_notification.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('retourne uniquement les notifications non lues jamais signalées',
      () async {
    final tracker = MissedNotificationTracker();
    final unread = _notification('unread');
    final read = _notification('read', isRead: true);

    await tracker.markSignaled([_notification('already-signaled')]);

    final missed = await tracker.unseenUnread([
      unread,
      read,
      _notification('already-signaled'),
    ]);

    expect(missed.map((item) => item.id), ['unread']);
  });

  test('ne résume pas deux fois la même notification', () async {
    final tracker = MissedNotificationTracker();
    final notification = _notification('reservation');

    expect(await tracker.unseenUnread([notification]), [notification]);
    await tracker.markSignaled([notification]);
    expect(await tracker.unseenUnread([notification]), isEmpty);
  });

  test('ne résume pas une notification déjà affichée par Firebase', () async {
    SharedPreferences.setMockInitialValues({
      'handled_fcm_event_ids': ['delivered'],
    });
    final tracker = MissedNotificationTracker();

    final missed = await tracker.unseenUnread([
      _notification('delivered'),
      _notification('actually-missed'),
    ]);

    expect(missed.map((item) => item.id), ['actually-missed']);
  });
}

AppNotification _notification(String id, {bool isRead = false}) {
  return AppNotification(
    id: id,
    type: 'NEW_RESERVATION',
    title: 'Titre',
    message: 'Message',
    isRead: isRead,
    createdAt: DateTime(2026, 9, 9),
  );
}
