import 'package:dio/dio.dart';
import 'package:opassage/shared/models/api_response.dart';

/// Accès aux endpoints hôte du backend. Toutes les réponses sont
/// enveloppées dans ApiResponse ; les listes paginées Spring exposent
/// leur contenu sous data.content.
class HoteRemoteDatasource {
  final Dio _dio;

  HoteRemoteDatasource(this._dio);

  Map<String, dynamic> _unwrap(Response<dynamic> response, String fallback) {
    final apiResponse = ApiResponse<Map<String, dynamic>>.fromJson(
      response.data as Map<String, dynamic>,
      (json) => json as Map<String, dynamic>,
    );
    if (!apiResponse.success || apiResponse.data == null) {
      throw Exception(apiResponse.message ?? fallback);
    }
    return apiResponse.data!;
  }

  void _unwrapVoid(Response<dynamic> response, String fallback) {
    final body = response.data as Map<String, dynamic>;
    final success = body['success'] == true;
    if (!success) {
      throw Exception(body['message'] as String? ?? fallback);
    }
  }

  List<Map<String, dynamic>> _content(Map<String, dynamic> page) {
    final content = page['content'];
    if (content is! List) return const [];
    return content.whereType<Map<String, dynamic>>().toList(growable: false);
  }

  /// Chambres de l'hôte — liste simple (non paginée).
  Future<List<Map<String, dynamic>>> getMyRooms() async {
    final response = await _dio.get('/rooms/my');
    final apiResponse = ApiResponse<List<dynamic>>.fromJson(
      response.data as Map<String, dynamic>,
      (json) => json as List<dynamic>,
    );
    if (!apiResponse.success || apiResponse.data == null) {
      throw Exception(apiResponse.message ?? 'Espaces indisponibles');
    }
    return apiResponse.data!
        .whereType<Map<String, dynamic>>()
        .toList(growable: false);
  }

  /// Équipements applicables aux établissements (ESTABLISHMENT + BOTH).
  Future<List<Map<String, dynamic>>> getEstablishmentFeatures() async {
    final response = await _dio.get('/features');
    final apiResponse = ApiResponse<List<dynamic>>.fromJson(
      response.data as Map<String, dynamic>,
      (json) => json as List<dynamic>,
    );
    if (!apiResponse.success || apiResponse.data == null) {
      throw Exception(apiResponse.message ?? 'Équipements indisponibles');
    }
    return apiResponse.data!
        .whereType<Map<String, dynamic>>()
        .where((f) =>
            f['applicableTo'] == 'ESTABLISHMENT' ||
            f['applicableTo'] == 'BOTH')
        .toList(growable: false);
  }

  /// Equipements applicables aux chambres (ROOM + BOTH).
  Future<List<Map<String, dynamic>>> getRoomFeatures() async {
    final response = await _dio.get(
      '/features',
      queryParameters: {'applicableTo': 'ROOM'},
    );
    final apiResponse = ApiResponse<List<dynamic>>.fromJson(
      response.data as Map<String, dynamic>,
      (json) => json as List<dynamic>,
    );
    if (!apiResponse.success || apiResponse.data == null) {
      throw Exception(apiResponse.message ?? 'Equipements indisponibles');
    }
    return apiResponse.data!
        .whereType<Map<String, dynamic>>()
        .toList(growable: false);
  }

  /// Crée l'établissement — retourne son id.
  Future<String> createEstablishment(Map<String, dynamic> payload) async {
    final response = await _dio.post('/establishments', data: payload);
    final body = _unwrap(response, "Échec de la création de l'espace");
    return body['id'] as String;
  }

  Future<void> setEstablishmentFeatures(
      String establishmentId, List<String> featureIds) async {
    final response = await _dio.put(
      '/establishments/$establishmentId/features',
      data: featureIds.map((id) => {'featureId': id}).toList(),
    );
    _unwrap(response, 'Échec de l\'enregistrement des équipements');
  }

  Future<void> uploadEstablishmentPhotos(
      String establishmentId, List<String> filePaths) async {
    final form = FormData();
    for (final path in filePaths) {
      form.files.add(MapEntry(
        'photos',
        await MultipartFile.fromFile(path),
      ));
    }
    final response = await _dio.post(
      '/establishments/$establishmentId/photos',
      data: form,
    );
    _unwrap(response, "Échec de l'envoi des photos");
  }

  Future<Map<String, dynamic>> getWalletBalance() async {
    final response = await _dio.get('/wallet/me/balance');
    return _unwrap(response, 'Solde indisponible');
  }

  Future<List<Map<String, dynamic>>> getWithdrawalMethods() async {
    final response = await _dio.get('/payment-methods/withdrawal-eligible');
    final apiResponse = ApiResponse<List<dynamic>>.fromJson(
      response.data as Map<String, dynamic>,
      (json) => json as List<dynamic>,
    );
    if (!apiResponse.success || apiResponse.data == null) {
      throw Exception(apiResponse.message ?? 'Moyens de retrait indisponibles');
    }
    return apiResponse.data!
        .whereType<Map<String, dynamic>>()
        .toList(growable: false);
  }

  Future<List<Map<String, dynamic>>> getWalletTransactions({
    int size = 100,
  }) async {
    final response = await _dio.get(
      '/wallet/me/transactions',
      queryParameters: {'page': 0, 'size': size, 'sort': 'createdAt,desc'},
    );
    return _content(_unwrap(response, 'Transactions indisponibles'));
  }

  Future<Map<String, dynamic>> createWithdrawal(
    Map<String, dynamic> payload,
  ) async {
    final response = await _dio.post('/wallet/withdrawals', data: payload);
    return _unwrap(response, 'Demande de retrait impossible');
  }

  Future<Map<String, dynamic>> getStats() async {
    final response = await _dio.get('/reservations/host/stats');
    return _unwrap(response, 'Statistiques indisponibles');
  }

  Future<List<Map<String, dynamic>>> getMyEstablishments({
    int size = 100,
  }) async {
    final response = await _dio.get(
      '/establishments/my',
      queryParameters: {'page': 0, 'size': size},
    );
    return _content(_unwrap(response, 'Établissements indisponibles'));
  }

  Future<Map<String, dynamic>> getEstablishment(String id) async {
    final response = await _dio.get('/establishments/$id');
    return _unwrap(response, 'Residence indisponible');
  }

  Future<Map<String, dynamic>> updateEstablishment(
    String id,
    Map<String, dynamic> payload,
  ) async {
    final response = await _dio.put('/establishments/$id', data: payload);
    return _unwrap(response, 'Modification impossible');
  }

  Future<void> deleteEstablishment(String id) async {
    final response = await _dio.delete('/establishments/$id');
    _unwrapVoid(response, 'Suppression impossible');
  }

  Future<Map<String, dynamic>> createRoom(
    String establishmentId,
    Map<String, dynamic> payload,
  ) async {
    final response = await _dio.post(
      '/establishments/$establishmentId/rooms',
      data: payload,
    );
    return _unwrap(response, 'Creation de la chambre impossible');
  }

  Future<void> deleteRoom(String roomId) async {
    final response = await _dio.delete('/rooms/$roomId');
    _unwrapVoid(response, 'Suppression impossible');
  }

  Future<void> uploadRoomPhotos(String roomId, List<String> filePaths) async {
    final form = FormData();
    for (final path in filePaths) {
      form.files.add(MapEntry(
        'photos',
        await MultipartFile.fromFile(path),
      ));
    }
    final response = await _dio.post('/rooms/$roomId/photos', data: form);
    _unwrap(response, "Echec de l'envoi des photos");
  }

  Future<void> updateRoomFeatures(
    String roomId,
    List<Map<String, dynamic>> payload,
  ) async {
    final response = await _dio.put('/rooms/$roomId/features', data: payload);
    _unwrap(response, "Echec de l'enregistrement des equipements");
  }

  Future<List<Map<String, dynamic>>> getReservations({
    int page = 0,
    int size = 50,
  }) async {
    final response = await _dio.get(
      '/reservations/host',
      queryParameters: {
        'page': page,
        'size': size,
        'sort': 'createdAt,desc',
      },
    );
    return _content(_unwrap(response, 'Réservations indisponibles'));
  }

  Future<void> approve(String reservationId) async {
    final response = await _dio.put('/reservations/$reservationId/approve');
    _unwrap(response, "Échec de l'approbation");
  }

  Future<void> reject(String reservationId, {String? comment}) async {
    final response = await _dio.put(
      '/reservations/$reservationId/reject',
      data: comment != null && comment.isNotEmpty
          ? {'comment': comment}
          : null,
    );
    _unwrap(response, 'Échec du rejet');
  }

  /// Scan du QR à l'arrivée du client — retourne le numéro de
  /// réservation confirmée (check-in).
  Future<String> scanQr(String token) async {
    final response = await _dio.post('/qr/scan/$token');
    final apiResponse = ApiResponse<String>.fromJson(
      response.data as Map<String, dynamic>,
      (json) => json as String,
    );
    if (!apiResponse.success || apiResponse.data == null) {
      throw Exception(apiResponse.message ?? 'QR code invalide');
    }
    return apiResponse.data!;
  }
}
