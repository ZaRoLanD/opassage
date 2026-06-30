import 'package:dio/dio.dart';
import 'package:opassage/shared/models/api_response.dart';

class ReservationRemoteDatasource {
  final Dio _dio;

  ReservationRemoteDatasource(this._dio);

  Future<Map<String, dynamic>> createReservation({
    required String roomId,
    required String roomPricingId,
    required String checkInAt, // ISO 8601 local: "2024-01-15T14:30:00"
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
      throw Exception(apiResponse.message ?? 'Reservations indisponibles');
    }

    final content = apiResponse.data!['content'];
    if (content is! List) return const [];

    return content.whereType<Map<String, dynamic>>().toList(growable: false);
  }
}
