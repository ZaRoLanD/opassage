import 'package:dio/dio.dart';
import 'package:opassage/features/room/data/dto/room_detail_dto.dart';
import 'package:opassage/shared/models/api_response.dart';

class RoomRemoteDatasource {
  final Dio _dio;

  RoomRemoteDatasource(this._dio);

  Future<RoomDetailDto> getRoomById(String roomId) async {
    final response = await _dio.get('/rooms/$roomId');

    final apiResponse = ApiResponse<Map<String, dynamic>>.fromJson(
      response.data as Map<String, dynamic>,
      (json) => json as Map<String, dynamic>,
    );

    if (!apiResponse.success || apiResponse.data == null) {
      throw Exception('Chambre introuvable');
    }

    return RoomDetailDto.fromJson(apiResponse.data!);
  }
}
