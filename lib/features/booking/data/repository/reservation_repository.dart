import 'package:opassage/features/booking/data/datasource/reservation_remote_datasource.dart';
import 'package:opassage/features/booking/domain/models/reservation.dart';

class ReservationRepository {
  final ReservationRemoteDatasource _datasource;

  ReservationRepository(this._datasource);

  Future<Reservation> createReservation({
    required String roomId,
    required String roomPricingId,
    required DateTime checkInAt,
    required int guestCount,
    String? specialRequests,
  }) async {
    final checkInStr = _formatLocalDateTime(checkInAt);

    final data = await _datasource.createReservation(
      roomId: roomId,
      roomPricingId: roomPricingId,
      checkInAt: checkInStr,
      guestCount: guestCount,
      specialRequests: specialRequests,
    );

    return _fromJson(data);
  }

  Future<Reservation> getReservationById(String reservationId) async {
    final data = await _datasource.getReservationById(reservationId);
    return _fromJson(data);
  }

  Future<List<Reservation>> getMyReservations() async {
    final data = await _datasource.getMyReservations();
    return data.map(_fromJson).toList(growable: false);
  }

  Future<List<Reservation>> getHostReservations() async {
    final data = await _datasource.getHostReservations();
    return data.map(_fromJson).toList(growable: false);
  }

  Reservation _fromJson(Map<String, dynamic> j) {
    return Reservation(
      id: j['id']?.toString() ?? '',
      reservationNumber: j['reservationNumber']?.toString() ?? '',
      roomId: j['roomId']?.toString() ?? '',
      roomName: j['roomName']?.toString() ?? '',
      establishmentName: j['establishmentName']?.toString(),
      establishmentCity: j['establishmentCity']?.toString(),
      pricingType: j['pricingType']?.toString() ?? '',
      durationValue: (j['durationValue'] as num?)?.toInt() ?? 1,
      checkInAt: _parseDateTime(j['checkInAt']),
      checkOutAt: _parseDateTime(j['checkOutAt']),
      guestCount: (j['guestCount'] as num?)?.toInt() ?? 1,
      specialRequests: j['specialRequests']?.toString(),
      totalAmount: _toDouble(j['totalAmount']),
      depositAmount: _toDouble(j['depositAmount']),
      remainingAmount: _toDouble(j['remainingAmount']),
      status: j['status']?.toString() ?? 'PENDING',
      qrCodeToken: j['qrCodeToken']?.toString(),
      qrCodeExpiresAt: _parseNullableDateTime(j['qrCodeExpiresAt']),
      qrCodeUsed: j['qrCodeUsed'] as bool?,
      createdAt: _parseDateTime(j['createdAt']),
    );
  }

  DateTime _parseDateTime(dynamic v) {
    if (v == null) {
      throw FormatException('Date rÃ©servation manquante');
    }
    try {
      return DateTime.parse(v.toString());
    } on FormatException {
      throw FormatException('Date rÃ©servation invalide: $v');
    }
  }

  DateTime? _parseNullableDateTime(dynamic v) {
    if (v == null) return null;
    return DateTime.tryParse(v.toString());
  }

  double _toDouble(dynamic v) {
    if (v == null) return 0.0;
    return (v as num).toDouble();
  }

  String _formatLocalDateTime(DateTime dt) {
    final y = dt.year.toString().padLeft(4, '0');
    final mo = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    final h = dt.hour.toString().padLeft(2, '0');
    final mi = dt.minute.toString().padLeft(2, '0');
    final s = dt.second.toString().padLeft(2, '0');
    return '$y-$mo-${d}T$h:$mi:$s';
  }
}
