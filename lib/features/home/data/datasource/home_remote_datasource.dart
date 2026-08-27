import 'package:dio/dio.dart';
import 'package:opassage/features/home/data/dto/room_search_item_dto.dart';
import 'package:opassage/shared/models/api_response.dart';

class HomeRemoteDatasource {
  final Dio _dio;

  HomeRemoteDatasource(this._dio);

  Future<RoomSearchPageDto> searchRooms({
    String? city,
    String? type,
    String? neighborhood,
    int page = 0,
    int size = 10,
  }) async {
    final response = await _dio.get(
      '/rooms/search',
      queryParameters: {
        if (city != null) 'city': city,
        if (type != null) 'type': type,
        if (neighborhood != null) 'neighborhood': neighborhood,
        'page': page,
        'size': size,
      },
    );

    final apiResponse = ApiResponse<Map<String, dynamic>>.fromJson(
      response.data as Map<String, dynamic>,
      (json) => json as Map<String, dynamic>,
    );

    if (!apiResponse.success || apiResponse.data == null) {
      throw Exception(apiResponse.message ?? 'Recherche chambres indisponible');
    }

    return RoomSearchPageDto.fromJson(apiResponse.data!);
  }

  Future<List<Map<String, dynamic>>> getActivePromotions({
    String audience = 'OPASSEUR',
  }) async {
    final response = await _dio.get(
      '/promotions/active',
      queryParameters: {'audience': audience},
    );

    final apiResponse = ApiResponse<List<dynamic>>.fromJson(
      response.data as Map<String, dynamic>,
      (json) => json as List<dynamic>,
    );

    if (!apiResponse.success || apiResponse.data == null) {
      throw Exception(apiResponse.message ?? 'Promotions indisponibles');
    }

    return apiResponse.data!
        .whereType<Map<String, dynamic>>()
        .toList(growable: false);
  }

  Future<List<Map<String, dynamic>>> getHomePromotedRooms(
      {int limit = 10}) async {
    final response = await _dio.get(
      '/promotions/home',
      queryParameters: {'limit': limit},
    );

    final apiResponse = ApiResponse<List<dynamic>>.fromJson(
      response.data as Map<String, dynamic>,
      (json) => json as List<dynamic>,
    );

    if (!apiResponse.success || apiResponse.data == null) {
      throw Exception(apiResponse.message ?? 'Chambres promues indisponibles');
    }

    return apiResponse.data!
        .whereType<Map<String, dynamic>>()
        .toList(growable: false);
  }
}
