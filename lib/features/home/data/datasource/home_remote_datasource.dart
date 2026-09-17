import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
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

    final payload = apiResponse.data!;
    final rawContent = payload['content'];
    if (rawContent is! List) {
      throw const FormatException('Liste de chambres absente');
    }

    final rooms = <RoomSearchItemDto>[];
    for (final rawRoom in rawContent) {
      if (rawRoom is! Map<String, dynamic>) continue;
      try {
        rooms.add(RoomSearchItemDto.fromJson(rawRoom));
      } catch (error) {
        // Une chambre historique incomplète ne doit pas empêcher les autres
        // établissements valides de s'afficher sur la carte.
        debugPrint('[RoomSearch] Chambre ignorée: $error');
      }
    }
    if (rawContent.isNotEmpty && rooms.isEmpty) {
      throw const FormatException('Aucune chambre reçue n’est exploitable');
    }

    return RoomSearchPageDto(
      content: rooms,
      totalElements: _intValue(payload['totalElements']) ?? rooms.length,
      totalPages: _intValue(payload['totalPages']) ?? 0,
      first: _boolValue(payload['first']) ?? true,
      last: _boolValue(payload['last']) ?? true,
      number: _intValue(payload['number']) ?? 0,
      size: _intValue(payload['size']) ?? rooms.length,
    );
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

int? _intValue(Object? value) {
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString().trim() ?? '');
}

bool? _boolValue(Object? value) {
  if (value is bool) return value;
  return switch (value?.toString().trim().toLowerCase()) {
    'true' || '1' => true,
    'false' || '0' => false,
    _ => null,
  };
}
