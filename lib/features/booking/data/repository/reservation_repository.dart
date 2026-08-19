import 'package:opassage/features/booking/data/datasource/reservation_remote_datasource.dart';
import 'package:opassage/features/booking/domain/models/deposit_initiation.dart';
import 'package:opassage/features/booking/domain/models/reservation.dart';
import 'package:opassage/features/booking/domain/models/reservation_history_entry.dart';
import 'package:opassage/features/booking/domain/models/reservation_payment.dart';
import 'package:opassage/features/booking/domain/models/arrival_confirmation.dart';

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

  Future<List<ReservationHistoryEntry>> getReservationHistory(
    String reservationId,
  ) async {
    final data = await _datasource.getReservationHistory(reservationId);
    return data.map(_historyFromJson).toList(growable: false);
  }

  Future<List<ReservationPayment>> getReservationPayments(
    String reservationId,
  ) async {
    final data = await _datasource.getReservationPayments(reservationId);
    return data.map(_paymentFromJson).toList(growable: false);
  }

  /// Retourne l'initiation passerelle (Wave : URL à ouvrir puis
  /// webhook ; Djamo manuel : lien + montant attendu + déclaration),
  /// ou null si le paiement a été confirmé immédiatement
  /// (simulation / promo seul).
  Future<DepositInitiation?> processDeposit({
    required String reservationId,
    required double amount,
    String? provider,
    String? promoCode,
    double? promoAmount,
    String? discountCode,
  }) async {
    final payment = await _datasource.processDeposit(
      reservationId: reservationId,
      amount: amount,
      provider: provider,
      promoCode: promoCode,
      promoAmount: promoAmount,
      discountCode: discountCode,
    );
    if (payment == null) return null;

    return DepositInitiation(
      paymentId: payment['id']?.toString() ?? '',
      provider: payment['provider']?.toString() ?? '',
      paymentUrl: payment['paymentUrl']?.toString(),
      expectedAmount: payment['expectedAmount'] == null
          ? null
          : _toDouble(payment['expectedAmount']),
      declared: payment['declared'] == true,
    );
  }

  /// Déclaration d'un paiement Djamo effectué via le lien manuel.
  Future<void> declareDjamoPayment({
    required String paymentId,
    required String payerPhoneNumber,
    required String djamoTransactionReference,
  }) {
    return _datasource.declareDjamoPayment(
      paymentId: paymentId,
      payerPhoneNumber: payerPhoneNumber,
      djamoTransactionReference: djamoTransactionReference,
    );
  }

  Future<void> refreshDjamoPayment(String paymentId) {
    return _datasource.refreshDjamoPayment(paymentId);
  }

  Future<void> refundReservation({
    required String reservationId,
    required String refundChoice,
    String? reason,
  }) {
    return _datasource.refundReservation(
      reservationId: reservationId,
      refundChoice: refundChoice,
      reason: reason,
    );
  }

  Future<void> cancelUnpaidReservation({
    required String reservationId,
    String? reason,
  }) {
    return _datasource.cancelUnpaidReservation(
      reservationId: reservationId,
      reason: reason,
    );
  }

  Future<void> notifyHostOnTheWay(String reservationId) {
    return _datasource.notifyHostOnTheWay(reservationId);
  }

  Future<ArrivalConfirmation?> getPendingArrivalConfirmation() async {
    final data = await _datasource.getPendingArrivalConfirmation();
    return data == null ? null : ArrivalConfirmation.fromJson(data);
  }

  Future<ArrivalConfirmation> respondToArrivalConfirmation({
    required String reservationId,
    required bool coming,
  }) async {
    final data = await _datasource.respondToArrivalConfirmation(
      reservationId: reservationId,
      coming: coming,
    );
    return ArrivalConfirmation.fromJson(data);
  }

  Future<DepositInitiation> processFinalPayment({
    required String reservationId,
    required String provider,
  }) async {
    final payment = await _datasource.processFinalPayment(
      reservationId: reservationId,
      provider: provider,
    );
    return DepositInitiation(
      paymentId: payment['id']?.toString() ?? '',
      provider: payment['provider']?.toString() ?? provider,
      paymentUrl: payment['paymentUrl']?.toString(),
    );
  }

  Future<List<Reservation>> getMyReservations() async {
    final data = await _datasource.getMyReservations();
    return data.map(_fromJson).toList(growable: false);
  }

  Future<List<Reservation>> getHostReservations() async {
    final data = await _datasource.getHostReservations();
    return data.map(_fromJson).toList(growable: false);
  }

  Future<void> setReservationHidden({
    required String reservationId,
    required bool hidden,
  }) {
    return _datasource.setReservationHidden(
      reservationId: reservationId,
      hidden: hidden,
    );
  }

  Reservation _fromJson(Map<String, dynamic> j) {
    final paymentDisplayRemainingSeconds =
        (j['paymentDisplayRemainingSeconds'] as num?)?.toInt();
    return Reservation(
      id: j['id']?.toString() ?? '',
      reservationNumber: j['reservationNumber']?.toString() ?? '',
      roomId: j['roomId']?.toString() ?? '',
      roomName: j['roomName']?.toString() ?? '',
      establishmentName: j['establishmentName']?.toString(),
      establishmentCity: j['establishmentCity']?.toString(),
      establishmentLatitude: _toNullableDouble(j['establishmentLatitude']),
      establishmentLongitude: _toNullableDouble(j['establishmentLongitude']),
      hostPhoneNumber: j['hostPhoneNumber']?.toString(),
      pricingType: j['pricingType']?.toString() ?? '',
      durationValue: (j['durationValue'] as num?)?.toInt() ?? 1,
      checkInAt: _parseDateTime(j['checkInAt']),
      checkOutAt: _parseDateTime(j['checkOutAt']),
      cancellationDeadlineAt: _parseNullableDateTime(
        j['cancellationDeadlineAt'],
      ),
      guestCount: (j['guestCount'] as num?)?.toInt() ?? 1,
      specialRequests: j['specialRequests']?.toString(),
      totalAmount: _toDouble(j['totalAmount']),
      depositAmount: _toDouble(j['depositAmount']),
      paidAmount: _toDouble(j['paidAmount']),
      remainingAmount: _toDouble(j['remainingAmount']),
      status: j['status']?.toString() ?? 'PENDING',
      hostComment: j['hostComment']?.toString(),
      paymentProvider: j['paymentProvider']?.toString(),
      paymentType: j['paymentType']?.toString(),
      paymentAmount:
          j['paymentAmount'] == null ? null : _toDouble(j['paymentAmount']),
      paymentReference: j['paymentReference']?.toString(),
      transactionReference: j['transactionReference']?.toString(),
      providerTransactionId: j['providerTransactionId']?.toString(),
      paidAt: _parseNullableDateTime(j['paidAt']),
      qrCodeToken: j['qrCodeToken']?.toString(),
      qrCodeExpiresAt: _parseNullableDateTime(j['qrCodeExpiresAt']),
      qrCodeUsed: j['qrCodeUsed'] as bool?,
      approvedAt: _parseNullableDateTime(j['approvedAt']),
      expiresAt: _parseNullableDateTime(j['expiresAt']),
      paymentDisplayRemainingSeconds: paymentDisplayRemainingSeconds,
      paymentDisplayDeadline: paymentDisplayRemainingSeconds == null
          ? null
          : DateTime.now().add(
              Duration(seconds: paymentDisplayRemainingSeconds),
            ),
      createdAt: _parseDateTime(j['createdAt']),
    );
  }

  ReservationHistoryEntry _historyFromJson(Map<String, dynamic> j) {
    return ReservationHistoryEntry(
      id: j['id']?.toString() ?? '',
      oldStatus: j['oldStatus']?.toString(),
      newStatus: j['newStatus']?.toString() ?? '',
      changedBy: j['changedBy']?.toString(),
      comment: j['comment']?.toString(),
      createdAt: _parseDateTime(j['createdAt']),
    );
  }

  ReservationPayment _paymentFromJson(Map<String, dynamic> j) {
    return ReservationPayment(
      id: j['id']?.toString() ?? '',
      paymentReference: j['paymentReference']?.toString() ?? '',
      reservationId: j['reservationId']?.toString(),
      reservationNumber: j['reservationNumber']?.toString(),
      userId: j['userId']?.toString(),
      amount: _toDouble(j['amount']),
      provider: j['provider']?.toString(),
      paymentType: j['paymentType']?.toString(),
      status: j['status']?.toString(),
      transactionReference: j['transactionReference']?.toString(),
      providerTransactionId: j['providerTransactionId']?.toString(),
      providerResponse: j['providerResponse']?.toString(),
      paidAt: _parseNullableDateTime(j['paidAt']),
      createdAt: _parseNullableDateTime(j['createdAt']),
      updatedAt: _parseNullableDateTime(j['updatedAt']),
    );
  }

  DateTime _parseDateTime(dynamic v) {
    if (v == null) {
      throw FormatException('Date réservation manquante');
    }
    try {
      return DateTime.parse(v.toString());
    } on FormatException {
      throw FormatException('Date réservation invalide: $v');
    }
  }

  DateTime? _parseNullableDateTime(dynamic v) {
    if (v == null) return null;
    return DateTime.tryParse(v.toString());
  }

  double _toDouble(dynamic v) {
    if (v == null) return 0.0;
    if (v is num) return v.toDouble();
    return double.tryParse(v.toString()) ?? 0.0;
  }

  double? _toNullableDouble(dynamic v) {
    if (v == null) return null;
    if (v is num) return v.toDouble();
    return double.tryParse(v.toString());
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
