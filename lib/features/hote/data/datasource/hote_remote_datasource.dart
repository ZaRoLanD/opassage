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

  Future<List<Map<String, dynamic>>> getMyRooms({
    int page = 0,
    int size = 20,
  }) async {
    final response = await _dio.get(
      '/rooms/my/page',
      queryParameters: {'page': page, 'size': size, 'sort': 'createdAt,desc'},
    );
    return _content(_unwrap(response, 'Espaces indisponibles'));
  }

  /// Équipements applicables aux établissements (ESTABLISHMENT + BOTH).
  Future<List<Map<String, dynamic>>> getEstablishmentFeatures() async {
    final response = await _dio.get(
      '/features',
      queryParameters: {'applicableTo': 'ESTABLISHMENT'},
    );
    final apiResponse = ApiResponse<List<dynamic>>.fromJson(
      response.data as Map<String, dynamic>,
      (json) => json as List<dynamic>,
    );
    if (!apiResponse.success || apiResponse.data == null) {
      throw Exception(apiResponse.message ?? 'Équipements indisponibles');
    }
    return apiResponse.data!
        .whereType<Map<String, dynamic>>()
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
      String establishmentId, List<Map<String, dynamic>> payload) async {
    final response = await _dio.put(
      '/establishments/$establishmentId/features',
      data: payload,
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

  Future<Map<String, dynamic>> getDashboard() async {
    final response = await _dio.get('/hote/dashboard');
    return _unwrap(response, 'Tableau de bord indisponible');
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
    int page = 0,
    int size = 20,
  }) async {
    final response = await _dio.get(
      '/wallet/me/transactions',
      queryParameters: {'page': page, 'size': size, 'sort': 'createdAt,desc'},
    );
    return _content(_unwrap(response, 'Transactions indisponibles'));
  }

  Future<Map<String, dynamic>> createWithdrawal(
    Map<String, dynamic> payload,
  ) async {
    final response = await _dio.post('/wallet/withdrawals', data: payload);
    return _unwrap(response, 'Demande de retrait impossible');
  }

  Future<Map<String, dynamic>> getWithdrawalProfile() async {
    final response = await _dio.get('/wallet/withdrawals/profile');
    return _unwrap(response, 'Informations de retrait indisponibles');
  }

  Future<Map<String, dynamic>> lockWithdrawalProfile(
    Map<String, dynamic> payload,
  ) async {
    final response = await _dio.put(
      '/wallet/withdrawals/profile/lock',
      data: payload,
    );
    return _unwrap(response, 'Verrouillage des informations impossible');
  }

  Future<Map<String, dynamic>> getStats() async {
    final response = await _dio.get('/reservations/host/stats');
    return _unwrap(response, 'Statistiques indisponibles');
  }

  Future<List<Map<String, dynamic>>> getMyEstablishments({
    int page = 0,
    int size = 20,
  }) async {
    final response = await _dio.get(
      '/establishments/my',
      queryParameters: {'page': page, 'size': size},
    );
    return _content(_unwrap(response, 'Établissements indisponibles'));
  }

  Future<Map<String, dynamic>> getEstablishment(String id) async {
    final response = await _dio.get('/establishments/$id/manage');
    return _unwrap(response, 'Residence indisponible');
  }

  Future<Map<String, dynamic>> updateEstablishment(
    String id,
    Map<String, dynamic> payload,
  ) async {
    final response = await _dio.put('/establishments/$id', data: payload);
    return _unwrap(response, 'Modification impossible');
  }

  Future<Map<String, dynamic>> resubmitEstablishment(String id) async {
    final response = await _dio.put('/establishments/$id/resubmit');
    return _unwrap(response, 'Resoumission impossible');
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

  Future<Map<String, dynamic>> updateRoom(
    String roomId,
    Map<String, dynamic> payload,
  ) async {
    final response = await _dio.put('/rooms/$roomId', data: payload);
    return _unwrap(response, 'Modification de la chambre impossible');
  }

  Future<void> toggleRoomAvailability(String roomId) async {
    final response = await _dio.put('/rooms/$roomId/availability');
    _unwrapVoid(response, 'Modification de la disponibilite impossible');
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

  Future<void> deleteRoomPhoto(String roomId, String photoId) async {
    final response = await _dio.delete('/rooms/$roomId/photos/$photoId');
    _unwrapVoid(response, 'Suppression de la photo impossible');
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
    int size = 20,
    String? status,
    String? search,
  }) async {
    final response = await _dio.get(
      '/reservations/host',
      queryParameters: {
        'page': page,
        'size': size,
        'sort': 'createdAt,desc',
        if (status != null) 'status': status,
        if (search != null && search.trim().isNotEmpty) 'q': search.trim(),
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
      data: comment != null && comment.isNotEmpty ? {'comment': comment} : null,
    );
    _unwrap(response, 'Échec du rejet');
  }

  Future<void> reviewOpasseur({
    required String reservationId,
    required int rating,
    required String comment,
  }) async {
    final response = await _dio.post('/host-reviews', data: {
      'reservationId': reservationId,
      'rating': rating,
      'comment': comment,
    });
    _unwrap(response, "Échec de l'envoi de l'avis");
  }

  /// Scan du QR à l'arrivée du client — retourne le numéro de
  /// réservation confirmée (check-in).
  Future<Map<String, dynamic>> previewQr(String token) async {
    final response = await _dio.get('/qr/preview/$token');
    return _unwrap(response, 'QR code invalide');
  }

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
