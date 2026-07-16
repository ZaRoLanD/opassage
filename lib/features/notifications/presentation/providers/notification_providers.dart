import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:opassage/core/api/dio_provider.dart';
import 'package:opassage/core/cache/provider_cache.dart';
import 'package:opassage/features/notifications/data/datasource/notification_remote_datasource.dart';
import 'package:opassage/features/notifications/data/repository/notification_repository.dart';
import 'package:opassage/features/notifications/data/service/push_notification_service.dart';
import 'package:opassage/features/notifications/domain/models/app_notification.dart';

final notificationDatasourceProvider =
    Provider<NotificationRemoteDatasource>((ref) {
  return NotificationRemoteDatasource(ref.watch(dioProvider));
});

final notificationRepositoryProvider = Provider<NotificationRepository>((ref) {
  return NotificationRepository(ref.watch(notificationDatasourceProvider));
});

final pushNotificationServiceProvider =
    Provider<PushNotificationService>((ref) {
  final service = PushNotificationService(
    ref.watch(notificationRepositoryProvider),
  );
  ref.onDispose(() {
    service.dispose();
  });
  return service;
});

final myNotificationsProvider =
    FutureProvider.autoDispose<List<AppNotification>>((ref) {
  ref.cacheFor(const Duration(seconds: 30));
  return ref.watch(notificationRepositoryProvider).getMy();
});

final unreadNotificationCountProvider = FutureProvider.autoDispose<int>((ref) {
  ref.cacheFor(const Duration(seconds: 15));
  return ref.watch(notificationRepositoryProvider).getUnreadCount();
});
