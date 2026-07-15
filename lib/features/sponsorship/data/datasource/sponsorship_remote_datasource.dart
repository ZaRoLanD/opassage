import 'package:dio/dio.dart';
import 'package:opassage/shared/models/api_response.dart';

class SponsorshipRemoteDatasource {
  final Dio _dio;

  SponsorshipRemoteDatasource(this._dio);

  Future<List<Map<String, dynamic>>> getActiveSponsorships() async {
    final response = await _dio.get('/sponsorships/active');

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
}
