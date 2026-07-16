import 'package:dio/dio.dart';
import 'package:opassage/shared/models/api_response.dart';

class NotificationRemoteDatasource {
  final Dio _dio;

  NotificationRemoteDatasource(this._dio);

  Future<List<Map<String, dynamic>>> getMy({
    int page = 0,
    int size = 30,
  }) async {
    final response = await _dio.get(
      '/notifications/my',
      queryParameters: {'page': page, 'size': size},
    );

    final apiResponse = ApiResponse<Map<String, dynamic>>.fromJson(
      response.data as Map<String, dynamic>,
      (json) => json as Map<String, dynamic>,
    );

    if (!apiResponse.success || apiResponse.data == null) {
      throw Exception(apiResponse.message ?? 'Notifications indisponibles');
    }

    final content = apiResponse.data!['content'];
    if (content is! List) return const [];
    return content.whereType<Map<String, dynamic>>().toList(growable: false);
  }

  Future<int> getUnreadCount() async {
    final response = await _dio.get('/notifications/unread-count');

    final apiResponse = ApiResponse<Map<String, dynamic>>.fromJson(
      response.data as Map<String, dynamic>,
      (json) => json as Map<String, dynamic>,
    );

    if (!apiResponse.success || apiResponse.data == null) {
      throw Exception(apiResponse.message ?? 'Compteur indisponible');
    }

    return (apiResponse.data!['count'] as num?)?.toInt() ?? 0;
  }

  Future<void> markAsRead(String id) async {
    final response = await _dio.put('/notifications/$id/read');

    final apiResponse = ApiResponse<dynamic>.fromJson(
      response.data as Map<String, dynamic>,
      (json) => json,
    );

    if (!apiResponse.success) {
      throw Exception(apiResponse.message ?? 'Échec du marquage comme lu');
    }
  }

  Future<void> markAllAsRead() async {
    final response = await _dio.put('/notifications/read-all');

    final apiResponse = ApiResponse<dynamic>.fromJson(
      response.data as Map<String, dynamic>,
      (json) => json,
    );

    if (!apiResponse.success) {
      throw Exception(apiResponse.message ?? 'Échec du marquage global');
    }
  }

  Future<void> delete(String id) async {
    final response = await _dio.delete('/notifications/$id');

    final apiResponse = ApiResponse<dynamic>.fromJson(
      response.data as Map<String, dynamic>,
      (json) => json,
    );

    if (!apiResponse.success) {
      throw Exception(apiResponse.message ?? 'Échec de la suppression');
    }
  }

  Future<void> registerDeviceToken({
    required String token,
    required String platform,
    String? deviceId,
    String? appVersion,
  }) async {
    final response = await _dio.post(
      '/notifications/device-tokens',
      data: {
        'token': token,
        'platform': platform,
        if (deviceId != null) 'deviceId': deviceId,
        if (appVersion != null) 'appVersion': appVersion,
      },
    );

    final apiResponse = ApiResponse<dynamic>.fromJson(
      response.data as Map<String, dynamic>,
      (json) => json,
    );

    if (!apiResponse.success) {
      throw Exception(apiResponse.message ?? 'Token notification refuse');
    }
  }

  Future<void> deactivateDeviceToken(String token) async {
    final response = await _dio.delete(
      '/notifications/device-tokens',
      queryParameters: {'token': token},
    );

    final apiResponse = ApiResponse<dynamic>.fromJson(
      response.data as Map<String, dynamic>,
      (json) => json,
    );

    if (!apiResponse.success) {
      throw Exception(apiResponse.message ?? 'Token notification non retire');
    }
  }
}
