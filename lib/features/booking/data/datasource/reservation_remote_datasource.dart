import 'package:dio/dio.dart';
import 'package:opassage/shared/models/api_response.dart';

class ReservationRemoteDatasource {
  final Dio _dio;

  ReservationRemoteDatasource(this._dio);

  Future<Map<String, dynamic>> createReservation({
    required String roomId,
    required String roomPricingId,
    required String checkInAt,
    required int guestCount,
    String? specialRequests,
  }) async {
    final body = <String, dynamic>{
      'roomId': roomId,
      'roomPricingId': roomPricingId,
      'checkInAt': checkInAt,
      'guestCount': guestCount,
      if (specialRequests != null && specialRequests.isNotEmpty)
        'specialRequests': specialRequests,
    };

    final response = await _dio.post('/reservations', data: body);

    final apiResponse = ApiResponse<Map<String, dynamic>>.fromJson(
      response.data as Map<String, dynamic>,
      (json) => json as Map<String, dynamic>,
    );

    if (!apiResponse.success || apiResponse.data == null) {
      throw Exception(apiResponse.message ?? 'Erreur lors de la réservation');
    }

    return apiResponse.data!;
  }

  Future<Map<String, dynamic>> getReservationById(String reservationId) async {
    final response = await _dio.get('/reservations/$reservationId');

    final apiResponse = ApiResponse<Map<String, dynamic>>.fromJson(
      response.data as Map<String, dynamic>,
      (json) => json as Map<String, dynamic>,
    );

    if (!apiResponse.success || apiResponse.data == null) {
      throw Exception(apiResponse.message ?? 'Réservation indisponible');
    }

    return apiResponse.data!;
  }

  /// Paie l'acompte d'une réservation APPROVED en une seule ligne de
  /// paiement (Mobile Money / carte). Confirme la réservation et
  /// génère le QR code côté backend.
  Future<void> processDeposit({
    required String reservationId,
    required String provider,
    required double amount,
  }) async {
    final response = await _dio.post(
      '/payments/deposit',
      data: {
        'reservationId': reservationId,
        'payments': [
          {'provider': provider, 'amount': amount},
        ],
      },
    );

    final data = response.data as Map<String, dynamic>;
    if (data['success'] != true) {
      throw Exception(data['message']?.toString() ?? 'Paiement impossible');
    }
  }

  /// Annule une réservation CONFIRMED avec choix du mode de
  /// remboursement : PROMO_CREDIT (crédit O'Passage) ou CASH_REFUND
  /// (Mobile Money sous 72h).
  Future<void> refundReservation({
    required String reservationId,
    required String refundChoice,
    String? reason,
  }) async {
    final response = await _dio.put(
      '/reservations/$reservationId/refund',
      data: {
        'refundChoice': refundChoice,
        if (reason != null && reason.isNotEmpty) 'reason': reason,
      },
    );

    final data = response.data as Map<String, dynamic>;
    if (data['success'] != true) {
      throw Exception(data['message']?.toString() ?? 'Annulation impossible');
    }
  }

  Future<List<Map<String, dynamic>>> getReservationHistory(
    String reservationId,
  ) async {
    final response = await _dio.get('/reservations/$reservationId/history');

    final apiResponse = ApiResponse<List<dynamic>>.fromJson(
      response.data as Map<String, dynamic>,
      (json) => json as List<dynamic>,
    );

    if (!apiResponse.success || apiResponse.data == null) {
      throw Exception(apiResponse.message ?? 'Historique indisponible');
    }

    return apiResponse.data!
        .whereType<Map<String, dynamic>>()
        .toList(growable: false);
  }

  Future<List<Map<String, dynamic>>> getReservationPayments(
    String reservationId,
  ) async {
    final response = await _dio.get('/reservations/$reservationId/payments');

    final apiResponse = ApiResponse<List<dynamic>>.fromJson(
      response.data as Map<String, dynamic>,
      (json) => json as List<dynamic>,
    );

    if (!apiResponse.success || apiResponse.data == null) {
      throw Exception(apiResponse.message ?? 'Paiements indisponibles');
    }

    return apiResponse.data!
        .whereType<Map<String, dynamic>>()
        .toList(growable: false);
  }

  Future<List<Map<String, dynamic>>> getMyReservations({
    int page = 0,
    int size = 30,
  }) async {
    return _getReservationPage('/reservations/my', page: page, size: size);
  }

  Future<List<Map<String, dynamic>>> getHostReservations({
    int page = 0,
    int size = 30,
  }) async {
    return _getReservationPage('/reservations/host', page: page, size: size);
  }

  Future<List<Map<String, dynamic>>> _getReservationPage(
    String path, {
    required int page,
    required int size,
  }) async {
    final response = await _dio.get(
      path,
      queryParameters: {'page': page, 'size': size},
    );

    final apiResponse = ApiResponse<Map<String, dynamic>>.fromJson(
      response.data as Map<String, dynamic>,
      (json) => json as Map<String, dynamic>,
    );

    if (!apiResponse.success || apiResponse.data == null) {
      throw Exception(apiResponse.message ?? 'Réservations indisponibles');
    }

    final content = apiResponse.data!['content'];
    if (content is! List) return const [];

    return content.whereType<Map<String, dynamic>>().toList(growable: false);
  }
}
