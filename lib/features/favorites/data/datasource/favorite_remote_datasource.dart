import 'package:dio/dio.dart';
import 'package:opassage/features/home/data/dto/room_search_item_dto.dart';
import 'package:opassage/shared/models/api_response.dart';

class FavoriteRemoteDatasource {
  final Dio _dio;

  FavoriteRemoteDatasource(this._dio);

  Future<List<RoomSearchItemDto>> getFavorites() async {
    final response = await _dio.get('/favorites');

    final apiResponse = ApiResponse<List<dynamic>>.fromJson(
      response.data as Map<String, dynamic>,
      (json) => json as List<dynamic>,
    );

    if (!apiResponse.success || apiResponse.data == null) {
      throw Exception(apiResponse.message ?? 'Favoris indisponibles');
    }

    return apiResponse.data!
        .whereType<Map<String, dynamic>>()
        .map(RoomSearchItemDto.fromJson)
        .toList(growable: false);
  }

  Future<bool> isFavorite(String roomId) async {
    final response = await _dio.get('/favorites/$roomId');

    final apiResponse = ApiResponse<bool>.fromJson(
      response.data as Map<String, dynamic>,
      (json) => json as bool,
    );

    return apiResponse.data ?? false;
  }

  Future<void> addFavorite(String roomId) async {
    await _dio.post('/favorites/$roomId');
  }

  Future<void> removeFavorite(String roomId) async {
    await _dio.delete('/favorites/$roomId');
  }
}
