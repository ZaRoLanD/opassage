import 'package:dio/dio.dart';
import 'package:opassage/shared/models/api_response.dart';

class SponsorshipRemoteDatasource {
  final Dio _dio;

  SponsorshipRemoteDatasource(this._dio);

  Future<List<Map<String, dynamic>>> getActiveSponsorships({
    String? city,
  }) async {
    final normalizedCity = city?.trim();
    final response = await _dio.get(
      '/sponsorships/active',
      queryParameters: normalizedCity == null || normalizedCity.isEmpty
          ? null
          : {'city': normalizedCity},
    );

    final apiResponse = ApiResponse<List<dynamic>>.fromJson(
      response.data as Map<String, dynamic>,
      (json) => json as List<dynamic>,
    );

    if (!apiResponse.success || apiResponse.data == null) {
      throw Exception(apiResponse.message ?? 'Sponsorings indisponibles');
    }

    return apiResponse.data!
        .whereType<Map<String, dynamic>>()
        .toList(growable: false);
  }

  Future<List<Map<String, dynamic>>> getAvailability({
    required int year,
    required int month,
    required String roomId,
  }) async {
    final response = await _dio.get(
      '/sponsorships/availability',
      queryParameters: {'year': year, 'month': month, 'roomId': roomId},
    );
    return _readList(response.data, 'Disponibilités indisponibles');
  }

  Future<List<Map<String, dynamic>>> getMySponsorships() async {
    final response = await _dio.get('/sponsorships/my');
    return _readList(response.data, 'Sponsorings indisponibles');
  }

  Future<Map<String, dynamic>> createSponsorship(
      Map<String, dynamic> payload) async {
    final response = await _dio.post('/sponsorships', data: payload);
    final apiResponse = ApiResponse<Map<String, dynamic>>.fromJson(
      response.data as Map<String, dynamic>,
      (json) => json as Map<String, dynamic>,
    );
    if (!apiResponse.success || apiResponse.data == null) {
      throw Exception(
          apiResponse.message ?? 'Création du sponsoring impossible');
    }
    return apiResponse.data!;
  }

  List<Map<String, dynamic>> _readList(dynamic raw, String fallback) {
    final apiResponse = ApiResponse<List<dynamic>>.fromJson(
      raw as Map<String, dynamic>,
      (json) => json as List<dynamic>,
    );
    if (!apiResponse.success || apiResponse.data == null) {
      throw Exception(apiResponse.message ?? fallback);
    }
    return apiResponse.data!
        .whereType<Map<String, dynamic>>()
        .toList(growable: false);
  }
}
