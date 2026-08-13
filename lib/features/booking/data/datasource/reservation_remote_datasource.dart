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

  /// Paie l'acompte d'une réservation APPROVED. Compose les lignes de
  /// paiement : crédit promo (si fourni) puis Mobile Money / carte
  /// pour le restant. La somme doit égaler exactement l'acompte —
  /// vérifié côté backend. Confirme la réservation et génère le QR.
  /// Retourne le paiement passerelle PENDING (Wave ou Djamo manuel,
  /// avec son paymentUrl) si le backend fonctionne en mode passerelle
  /// réelle, null si le paiement a été confirmé immédiatement
  /// (simulation / promo seul).
  Future<Map<String, dynamic>?> processDeposit({
    required String reservationId,
    required double amount,
    String? provider,
    String? promoCode,
    double? promoAmount,
    String? discountCode,
  }) async {
    final lines = <Map<String, dynamic>>[];

    if (promoCode != null && promoAmount != null && promoAmount > 0) {
      lines.add({
        'provider': 'PROMO_CREDIT',
        'amount': promoAmount,
        'promoCode': promoCode,
      });
    }

    final remaining = amount - (promoAmount ?? 0);
    if (remaining > 0) {
      if (provider == null) {
        throw Exception(
          'Moyen de paiement requis pour le montant restant',
        );
      }
      lines.add({'provider': provider, 'amount': remaining});
    }

    final response = await _dio.post(
      '/payments/deposit',
      data: {
        'reservationId': reservationId,
        if (discountCode != null && discountCode.isNotEmpty)
          'discountCode': discountCode,
        'payments': lines,
      },
    );

    final data = response.data as Map<String, dynamic>;
    if (data['success'] != true) {
      throw Exception(data['message']?.toString() ?? 'Paiement impossible');
    }

    final payments = data['data'];
    if (payments is List) {
      for (final p in payments) {
        if (p is Map<String, dynamic> && p['paymentUrl'] != null) {
          return p;
        }
      }
    }
    return null;
  }

  /// Déclare un paiement effectué via le lien Djamo manuel : numéro
  /// utilisé + référence de transaction Djamo, pour vérification
  /// admin. Rejouable tant que le paiement n'a pas été vérifié.
  Future<void> declareDjamoPayment({
    required String paymentId,
    required String payerPhoneNumber,
    required String djamoTransactionReference,
  }) async {
    final response = await _dio.post(
      '/payments/$paymentId/djamo/declare',
      data: {
        'payerPhoneNumber': payerPhoneNumber,
        'djamoTransactionReference': djamoTransactionReference,
      },
    );

    final data = response.data as Map<String, dynamic>;
    if (data['success'] != true) {
      throw Exception(
        data['message']?.toString() ?? 'Déclaration impossible',
      );
    }
  }

  Future<void> refreshDjamoPayment(String paymentId) async {
    final response = await _dio.post(
      '/payments/$paymentId/djamo/refresh',
    );
    final data = response.data as Map<String, dynamic>;
    if (data['success'] != true) {
      throw Exception(
        data['message']?.toString() ?? 'Verification Djamo impossible',
      );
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

  Future<void> cancelUnpaidReservation({
    required String reservationId,
    String? reason,
  }) async {
    final response = await _dio.put(
      '/reservations/$reservationId/cancel',
      data: {
        if (reason != null && reason.isNotEmpty) 'comment': reason,
      },
    );
    final data = response.data as Map<String, dynamic>;
    if (data['success'] != true) {
      throw Exception(data['message']?.toString() ?? 'Annulation impossible');
    }
  }

  Future<void> notifyHostOnTheWay(String reservationId) async {
    final response = await _dio.post(
      '/reservations/$reservationId/on-the-way',
    );
    final data = response.data as Map<String, dynamic>;
    if (data['success'] != true) {
      throw Exception(
        data['message']?.toString() ?? "L'hote n'a pas pu etre prevenu",
      );
    }
  }

  Future<Map<String, dynamic>?> getPendingArrivalConfirmation() async {
    final response = await _dio.get('/reservations/my/arrival-confirmation');
    final body = response.data as Map<String, dynamic>;
    if (body['success'] != true) {
      throw Exception(
          body['message']?.toString() ?? 'Confirmation de venue indisponible');
    }
    final data = body['data'];
    return data is Map<String, dynamic> ? data : null;
  }

  Future<Map<String, dynamic>> respondToArrivalConfirmation({
    required String reservationId,
    required bool coming,
  }) async {
    final response = await _dio.post(
      '/reservations/$reservationId/arrival-confirmation',
      data: {'coming': coming},
    );
    final body = response.data as Map<String, dynamic>;
    final data = body['data'];
    if (body['success'] != true || data is! Map<String, dynamic>) {
      throw Exception(
          body['message']?.toString() ?? 'Réponse impossible à enregistrer');
    }
    return data;
  }

  Future<Map<String, dynamic>> processFinalPayment({
    required String reservationId,
    required String provider,
  }) async {
    final response = await _dio.post(
      '/payments/final',
      data: {'reservationId': reservationId, 'provider': provider},
    );
    final body = response.data as Map<String, dynamic>;
    final payments = body['data'];
    if (body['success'] != true || payments is! List || payments.isEmpty) {
      throw Exception(body['message']?.toString() ?? 'Paiement impossible');
    }
    final payment = payments.first;
    if (payment is! Map<String, dynamic>) {
      throw Exception('Réponse de paiement invalide');
    }
    return payment;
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
    int size = 50,
  }) async {
    return _getAllReservationPages('/reservations/my', size: size);
  }

  Future<List<Map<String, dynamic>>> getHostReservations({
    int size = 50,
  }) async {
    return _getAllReservationPages('/reservations/host', size: size);
  }

  Future<void> setReservationHidden({
    required String reservationId,
    required bool hidden,
  }) async {
    final response = await _dio.put(
      '/reservations/$reservationId/visibility',
      queryParameters: {'hidden': hidden},
    );
    final body = response.data as Map<String, dynamic>;
    if (body['success'] != true) {
      throw Exception(
        body['message']?.toString() ??
            'Impossible de modifier la visibilité de la réservation',
      );
    }
  }

  Future<List<Map<String, dynamic>>> _getAllReservationPages(
    String path, {
    required int size,
  }) async {
    final reservationsById = <String, Map<String, dynamic>>{};
    var page = 0;
    var totalPages = 1;

    while (page < totalPages) {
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

      final payload = apiResponse.data!;
      final content = payload['content'];
      if (content is! List) break;

      for (final reservation in content.whereType<Map<String, dynamic>>()) {
        final id = reservation['id']?.toString();
        if (id != null && id.isNotEmpty) reservationsById[id] = reservation;
      }

      totalPages = (payload['totalPages'] as num?)?.toInt() ?? 1;
      page++;
    }

    return reservationsById.values.toList(growable: false);
  }
}
