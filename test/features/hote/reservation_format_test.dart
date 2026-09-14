import 'package:flutter_test/flutter_test.dart';
import 'package:opassage/features/hote/domain/models/host_models.dart';
import 'package:opassage/features/hote/presentation/utils/reservation_format.dart';

void main() {
  HostReservation reservation({
    required String pricingType,
    required DateTime checkInAt,
    required DateTime checkOutAt,
  }) {
    return HostReservation(
      id: 'reservation-1',
      reservationNumber: 'RES-1',
      roomName: 'Chambre 1',
      pricingType: pricingType,
      establishmentName: 'Hôtel Test',
      opasseurName: 'Client Test',
      status: 'CONFIRMED',
      checkInAt: checkInAt,
      checkOutAt: checkOutAt,
      totalAmount: 50000,
      paidAmount: 25000,
    );
  }

  test('un long séjour du 12 à 14 h au 14 à 12 h affiche 2 nuitées', () {
    final value = reservation(
      pricingType: 'LONG_STAY',
      checkInAt: DateTime(2026, 9, 12, 14),
      checkOutAt: DateTime(2026, 9, 14, 12),
    );

    expect(durationLabel(value), '(2 nuitées)');
  });

  test('un court séjour de moins de 24 heures affiche bien une nuitée', () {
    final value = reservation(
      pricingType: 'SHORT_STAY',
      checkInAt: DateTime(2026, 9, 12, 14),
      checkOutAt: DateTime(2026, 9, 13, 12),
    );

    expect(durationLabel(value), '(1 nuitée)');
  });

  test('une réservation dayuse reste affichée en heures', () {
    final value = reservation(
      pricingType: 'REPOS',
      checkInAt: DateTime(2026, 9, 12, 14),
      checkOutAt: DateTime(2026, 9, 12, 18),
    );

    expect(durationLabel(value), '(4 h)');
  });
}
