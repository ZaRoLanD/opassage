import 'package:dio/dio.dart';
import 'package:opassage/features/search/data/dto/location_dto.dart';
import 'package:opassage/shared/models/api_response.dart';

class SearchRemoteDatasource {
  final Dio _dio;

  SearchRemoteDatasource(this._dio);

  Future<List<LocationDto>> searchLocations(String query) async {
    if (query.trim().length < 2) return [];

    final response = await _dio.get(
      '/locations/search',
      queryParameters: {'q': query.trim()},
    );

    final apiResponse = ApiResponse<List<dynamic>>.fromJson(
      response.data as Map<String, dynamic>,
      (json) => json as List<dynamic>,
    );

    if (!apiResponse.success || apiResponse.data == null) {
      throw Exception(apiResponse.message ?? 'Recherche lieux indisponible');
    }

    return apiResponse.data!
        .map((e) => LocationDto.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}
