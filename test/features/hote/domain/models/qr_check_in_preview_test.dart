import 'package:flutter_test/flutter_test.dart';
import 'package:opassage/features/hote/domain/models/host_models.dart';

void main() {
  test('parse les détails de prévisualisation du check-in', () {
    final preview = QrCheckInPreview.fromJson({
      'reservationId': 'reservation-id',
      'reservationNumber': 'RES-001',
      'opasseurName': 'Awa Koné',
      'opasseurPhone': '+2250102030405',
      'establishmentName': 'Hôtel Test',
      'roomName': 'Suite 4',
      'guestCount': 2,
      'checkInAt': '2026-09-21T18:00:00',
      'checkOutAt': '2026-09-21T22:00:00',
      'totalAmount': 20000,
      'depositAmount': 4000,
      'paidAmount': 20000,
      'remainingAmount': 0,
      'specialRequests': 'Lit supplémentaire',
    });

    expect(preview.reservationNumber, 'RES-001');
    expect(preview.opasseurName, 'Awa Koné');
    expect(preview.guestCount, 2);
    expect(preview.totalAmount, 20000);
    expect(preview.remainingAmount, 0);
  });
}
