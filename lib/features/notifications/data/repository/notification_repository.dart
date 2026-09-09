import 'package:opassage/features/notifications/data/datasource/notification_remote_datasource.dart';
import 'package:opassage/features/notifications/domain/models/app_notification.dart';

class NotificationRepository {
  final NotificationRemoteDatasource _datasource;

  NotificationRepository(this._datasource);

  Future<List<AppNotification>> getMy({
    int page = 0,
    int size = 30,
  }) async {
    final items = await _datasource.getMy(page: page, size: size);
    return items.map(AppNotification.fromJson).toList(growable: false);
  }

  Future<int> getUnreadCount() => _datasource.getUnreadCount();

  Future<void> markAsRead(String id) => _datasource.markAsRead(id);

  Future<void> markAllAsRead() => _datasource.markAllAsRead();

  Future<void> deleteNotification(String id) => _datasource.delete(id);

  Future<void> registerDeviceToken({
    required String token,
    required String platform,
    String? deviceId,
    String? appVersion,
  }) {
    return _datasource.registerDeviceToken(
      token: token,
      platform: platform,
      deviceId: deviceId,
      appVersion: appVersion,
    );
  }

  Future<void> deactivateDeviceToken(String token) {
    return _datasource.deactivateDeviceToken(token);
  }
}
