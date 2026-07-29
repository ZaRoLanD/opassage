import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opassage/features/booking/data/datasource/reservation_remote_datasource.dart';
import 'package:opassage/features/booking/data/repository/reservation_repository.dart';

void main() {
  test("conserve le numero de l'hote dans le detail de reservation", () async {
    final repository = ReservationRepository(
      _FakeReservationDatasource({
        'id': 'reservation-1',
        'reservationNumber': 'RES-001',
        'roomId': 'room-1',
        'roomName': 'Chambre test',
        'hostPhoneNumber': '+2250700000000',
        'pricingType': 'REPOS',
        'durationValue': 1,
        'checkInAt': '2026-08-01T12:00:00',
        'checkOutAt': '2026-08-01T13:00:00',
        'guestCount': 1,
        'totalAmount': 1000,
        'depositAmount': 200,
        'paidAmount': 200,
        'remainingAmount': 800,
        'status': 'CONFIRMED',
        'createdAt': '2026-07-29T10:00:00',
      }),
    );

    final reservation = await repository.getReservationById('reservation-1');

    expect(reservation.hostPhoneNumber, '+2250700000000');
  });
}

class _FakeReservationDatasource extends ReservationRemoteDatasource {
  final Map<String, dynamic> response;

  _FakeReservationDatasource(this.response) : super(Dio());

  @override
  Future<Map<String, dynamic>> getReservationById(String reservationId) async {
    return response;
  }
}
