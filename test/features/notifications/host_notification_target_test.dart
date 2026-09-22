import 'package:flutter_test/flutter_test.dart';
import 'package:opassage/features/notifications/domain/models/app_notification.dart';
import 'package:opassage/features/notifications/presentation/utils/host_notification_target.dart';

void main() {
  test('une référence réservation est prioritaire sur le type financier', () {
    final target = hostNotificationTarget(
      _notification('DEPOSIT_RECEIVED', referenceType: 'RESERVATION'),
    );

    expect(target.destination, HostNotificationDestination.reservations);
    expect(target.reservationFilter, 'CONFIRMED');
  });

  test('un paiement promo ouvre les réservations confirmées', () {
    final target = hostNotificationTarget(
      _notification('PROMO_PAYMENT_RECEIVED', referenceType: 'RESERVATION'),
    );

    expect(target.destination, HostNotificationDestination.reservations);
    expect(target.reservationFilter, 'CONFIRMED');
  });

  test('les mouvements de retrait ouvrent le portefeuille', () {
    final target = hostNotificationTarget(
      _notification('WITHDRAWAL_COMPLETED', referenceType: 'WITHDRAWAL'),
    );

    expect(target.destination, HostNotificationDestination.wallet);
  });

  test('les types de réservation ouvrent le filtre correspondant', () {
    final expectations = {
      'NEW_RESERVATION': 'PENDING',
      'PENDING_RESERVATION_REMINDER': 'PENDING',
      'RESERVATION_CONFIRMED': 'CONFIRMED',
      'CLIENT_ON_THE_WAY': 'CONFIRMED',
      'ACCESS_VALIDATED': 'CHECKED_IN',
      'RESERVATION_COMPLETED': 'FULFILLED',
      'RESERVATION_CANCELLED': null,
      'RESERVATION_EXPIRED': null,
      'REFUND_PROCESSED': null,
    };

    for (final entry in expectations.entries) {
      final target = hostNotificationTarget(_notification(entry.key));
      expect(
        target.destination,
        HostNotificationDestination.reservations,
        reason: entry.key,
      );
      expect(target.reservationFilter, entry.value, reason: entry.key);
    }
  });

  test('une annonce générale ne redirige pas vers les réservations', () {
    final target = hostNotificationTarget(_notification('ADMIN_BROADCAST'));

    expect(target.destination, HostNotificationDestination.none);
  });

  test('le routage normalise les valeurs reçues du push', () {
    final target = hostNotificationTargetFromValues(
      type: ' reservation_modified ',
      referenceType: ' reservation ',
    );

    expect(target.destination, HostNotificationDestination.reservations);
    expect(target.reservationFilter, isNull);
  });
}

AppNotification _notification(String type, {String? referenceType}) {
  return AppNotification(
    id: type,
    type: type,
    title: 'Titre',
    message: 'Message',
    isRead: false,
    referenceType: referenceType,
    createdAt: DateTime(2026, 9, 9),
  );
}
