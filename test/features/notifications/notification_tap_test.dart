import 'package:flutter_test/flutter_test.dart';
import 'package:opassage/features/notifications/domain/models/notification_tap.dart';

void main() {
  test('le payload conserve toutes les informations de navigation', () {
    final source = NotificationTap.fromRemoteData({
      'type': 'new_reservation',
      'referenceId': 'reservation-42',
      'referenceType': 'reservation',
    });

    final decoded = NotificationTap.fromPayload(source.toPayload());

    expect(decoded?.type, 'NEW_RESERVATION');
    expect(decoded?.referenceId, 'reservation-42');
    expect(decoded?.referenceType, 'RESERVATION');
  });

  test('le résumé de notifications ouvre la liste des notifications', () {
    final tap = NotificationTap.fromPayload(
      NotificationTap.notificationsPayload,
    );

    expect(tap?.openNotifications, isTrue);
  });

  test('un ancien payload reste interprété comme une réservation', () {
    final tap = NotificationTap.fromPayload('reservation-ancienne');

    expect(tap?.referenceId, 'reservation-ancienne');
    expect(tap?.referenceType, 'RESERVATION');
  });
}
