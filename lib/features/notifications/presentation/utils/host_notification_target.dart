import 'package:opassage/features/notifications/domain/models/app_notification.dart';

enum HostNotificationDestination { reservations, wallet, none }

class HostNotificationTarget {
  final HostNotificationDestination destination;
  final String? reservationFilter;

  const HostNotificationTarget(this.destination, {this.reservationFilter});
}

const _reservationTypes = {
  'NEW_RESERVATION',
  'PENDING_RESERVATION_REMINDER',
  'RESERVATION_APPROVED',
  'PAYMENT_REMINDER',
  'RESERVATION_CONFIRMED',
  'CLIENT_ON_THE_WAY',
  'ARRIVAL_CONFIRMATION_REQUIRED',
  'CHECKOUT_REMINDER',
  'RESERVATION_COMPLETED',
  'RESERVATION_CANCELLED',
  'RESERVATION_EXPIRED',
  'DEPOSIT_RECEIVED',
  'ACCESS_VALIDATED',
  'REFUND_REQUESTED',
  'REFUND_PROCESSED',
};

const _walletTypes = {
  'WITHDRAWAL_COMPLETED',
  'WITHDRAWAL_REJECTED',
};

bool isHostReservationNotificationType(String? type) =>
    type != null && _reservationTypes.contains(type);

HostNotificationTarget hostNotificationTarget(AppNotification notification) {
  final referenceType = notification.referenceType?.trim().toUpperCase();
  if (referenceType == 'RESERVATION') {
    return HostNotificationTarget(
      HostNotificationDestination.reservations,
      reservationFilter: _reservationFilter(notification.type),
    );
  }
  if (referenceType == 'WITHDRAWAL') {
    return const HostNotificationTarget(HostNotificationDestination.wallet);
  }
  if (_reservationTypes.contains(notification.type)) {
    return HostNotificationTarget(
      HostNotificationDestination.reservations,
      reservationFilter: _reservationFilter(notification.type),
    );
  }
  if (_walletTypes.contains(notification.type)) {
    return const HostNotificationTarget(HostNotificationDestination.wallet);
  }
  return const HostNotificationTarget(HostNotificationDestination.none);
}

String? _reservationFilter(String type) => switch (type) {
      'NEW_RESERVATION' || 'PENDING_RESERVATION_REMINDER' => 'PENDING',
      'DEPOSIT_RECEIVED' ||
      'RESERVATION_CONFIRMED' ||
      'CLIENT_ON_THE_WAY' =>
        'CONFIRMED',
      'ACCESS_VALIDATED' => 'CHECKED_IN',
      'RESERVATION_COMPLETED' => 'FULFILLED',
      _ => null,
    };
