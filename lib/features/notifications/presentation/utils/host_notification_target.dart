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
  'PROMO_PAYMENT_RECEIVED',
  'ACCESS_VALIDATED',
  'REFUND_REQUESTED',
  'REFUND_PROCESSED',
  'RESERVATION_MODIFIED',
};

const _walletTypes = {
  'WITHDRAWAL_COMPLETED',
  'WITHDRAWAL_REJECTED',
};

bool isHostReservationNotificationType(String? type) =>
    type != null && _reservationTypes.contains(type.trim().toUpperCase());

HostNotificationTarget hostNotificationTarget(AppNotification notification) {
  return hostNotificationTargetFromValues(
    type: notification.type,
    referenceType: notification.referenceType,
  );
}

HostNotificationTarget hostNotificationTargetFromValues({
  String? type,
  String? referenceType,
}) {
  final normalizedType = type?.trim().toUpperCase();
  final normalizedReferenceType = referenceType?.trim().toUpperCase();
  if (normalizedReferenceType == 'RESERVATION') {
    return HostNotificationTarget(
      HostNotificationDestination.reservations,
      reservationFilter: _reservationFilter(normalizedType),
    );
  }
  if (normalizedReferenceType == 'WITHDRAWAL') {
    return const HostNotificationTarget(HostNotificationDestination.wallet);
  }
  if (_reservationTypes.contains(normalizedType)) {
    return HostNotificationTarget(
      HostNotificationDestination.reservations,
      reservationFilter: _reservationFilter(normalizedType),
    );
  }
  if (_walletTypes.contains(normalizedType)) {
    return const HostNotificationTarget(HostNotificationDestination.wallet);
  }
  return const HostNotificationTarget(HostNotificationDestination.none);
}

String? _reservationFilter(String? type) => switch (type) {
      'NEW_RESERVATION' || 'PENDING_RESERVATION_REMINDER' => 'PENDING',
      'DEPOSIT_RECEIVED' ||
      'PROMO_PAYMENT_RECEIVED' ||
      'RESERVATION_CONFIRMED' ||
      'CLIENT_ON_THE_WAY' =>
        'CONFIRMED',
      'ACCESS_VALIDATED' => 'CHECKED_IN',
      'RESERVATION_COMPLETED' => 'FULFILLED',
      _ => null,
    };
