import 'package:dio/dio.dart';
import 'package:opassage/shared/models/api_response.dart';

class SupportContactRemoteDatasource {
  final Dio _dio;

  SupportContactRemoteDatasource(this._dio);

  Future<Map<String, dynamic>> getSupportContact() async {
    final response = await _dio.get('/support-contact');

    final apiResponse = ApiResponse<Map<String, dynamic>>.fromJson(
      response.data as Map<String, dynamic>,
      (json) => json as Map<String, dynamic>,
    );

    if (!apiResponse.success || apiResponse.data == null) {
      throw Exception(
        apiResponse.message ?? 'Coordonnées du support indisponibles',
      );
    }

    return apiResponse.data!;
  }
}
