import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:opassage/features/booking/domain/models/reservation.dart';
import 'package:opassage/features/booking/presentation/utils/reservation_period_format.dart';

void main() {
  setUpAll(() => initializeDateFormatting('fr_FR'));

  Reservation reservation({
    required String pricingType,
    required int durationValue,
    required DateTime checkInAt,
    required DateTime checkOutAt,
  }) {
    return Reservation(
      id: 'reservation-1',
      reservationNumber: 'RES-1',
      roomId: 'room-1',
      roomName: 'Chambre 1',
      pricingType: pricingType,
      durationValue: durationValue,
      checkInAt: checkInAt,
      checkOutAt: checkOutAt,
      guestCount: 1,
      totalAmount: 50000,
      depositAmount: 25000,
      remainingAmount: 25000,
      status: 'CONFIRMED',
      createdAt: DateTime(2026, 9, 1),
    );
  }

  test('affiche deux nuitées pour le long séjour du 12 au 14 septembre', () {
    final value = reservation(
      pricingType: 'LONG_STAY',
      durationValue: 2,
      checkInAt: DateTime(2026, 9, 12, 14),
      checkOutAt: DateTime(2026, 9, 14, 12),
    );

    expect(reservationDurationLabel(value), '2 nuitées');
    expect(reservationDateTimeLabel(value.checkInAt), contains("à 14h00"));
    expect(reservationDateTimeLabel(value.checkOutAt), contains("à 12h00"));
    expect(reservationCompactPeriodLabel(value), contains('2 nuitées'));
  });

  test('conserve une durée en heures pour le dayuse', () {
    final value = reservation(
      pricingType: 'REPOS',
      durationValue: 1,
      checkInAt: DateTime(2026, 9, 12, 14),
      checkOutAt: DateTime(2026, 9, 12, 18, 30),
    );

    expect(reservationDurationLabel(value), '4 h 30 min');
  });
}
