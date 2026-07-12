import 'package:flutter_test/flutter_test.dart';
import 'package:opassage/features/hote/domain/models/host_models.dart';

void main() {
  group('HostReservation.fromJson', () {
    test('parse les nouveaux champs établissement/tarif', () {
      final reservation = HostReservation.fromJson({
        'id': 'r1',
        'reservationNumber': 'RES-001',
        'roomName': 'Studio',
        'establishmentName': 'Résidences Palmier',
        'establishmentType': 'RESIDENCE_MEUBLEE',
        'city': 'Cocody',
        'neighborhood': 'Palmeraie',
        'opasseurName': 'Jean D.',
        'status': 'PENDING',
        'totalAmount': 55000,
        'paidAmount': 0,
        'unitPrice': 10000,
        'depositAmount': 30000,
      });

      expect(reservation.establishmentType, 'RESIDENCE_MEUBLEE');
      expect(reservation.city, 'Cocody');
      expect(reservation.neighborhood, 'Palmeraie');
      expect(reservation.unitPrice, 10000.0);
      expect(reservation.depositAmount, 30000.0);
    });

    test('les nouveaux champs sont null quand absents', () {
      final reservation = HostReservation.fromJson({
        'id': 'r2',
        'reservationNumber': 'RES-002',
        'roomName': 'Chambre',
        'establishmentName': 'Hôtel X',
        'opasseurName': 'Marie K.',
        'status': 'PENDING',
        'totalAmount': 20000,
        'paidAmount': 0,
      });

      expect(reservation.establishmentType, isNull);
      expect(reservation.city, isNull);
      expect(reservation.neighborhood, isNull);
      expect(reservation.unitPrice, isNull);
      expect(reservation.depositAmount, isNull);
    });
  });
}
