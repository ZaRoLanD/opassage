import 'package:dio/dio.dart';
import 'package:opassage/shared/models/api_response.dart';

class SupportQuestionRemoteDatasource {
  final Dio _dio;

  SupportQuestionRemoteDatasource(this._dio);

  Future<Map<String, dynamic>> createQuestion({
    required String subject,
    required String message,
  }) async {
    final response = await _dio.post(
      '/support/questions',
      data: {'subject': subject, 'message': message},
    );

    final apiResponse = ApiResponse<Map<String, dynamic>>.fromJson(
      response.data as Map<String, dynamic>,
      (json) => json as Map<String, dynamic>,
    );

    if (!apiResponse.success || apiResponse.data == null) {
      throw Exception(apiResponse.message ?? "Échec de l'envoi de la question");
    }

    return apiResponse.data!;
  }

  Future<List<Map<String, dynamic>>> getMine({
    int page = 0,
    int size = 50,
  }) async {
    final response = await _dio.get(
      '/support/questions/mine',
      queryParameters: {'page': page, 'size': size, 'sort': 'createdAt,desc'},
    );

    final apiResponse = ApiResponse<Map<String, dynamic>>.fromJson(
      response.data as Map<String, dynamic>,
      (json) => json as Map<String, dynamic>,
    );

    if (!apiResponse.success || apiResponse.data == null) {
      throw Exception(apiResponse.message ?? 'Questions indisponibles');
    }

    final content = apiResponse.data!['content'];
    if (content is! List) return const [];
    return content.whereType<Map<String, dynamic>>().toList(growable: false);
  }

  Future<List<Map<String, dynamic>>> getFaq({
    int page = 0,
    int size = 50,
  }) async {
    final response = await _dio.get(
      '/support/faq',
      queryParameters: {'page': page, 'size': size},
    );

    final apiResponse = ApiResponse<Map<String, dynamic>>.fromJson(
      response.data as Map<String, dynamic>,
      (json) => json as Map<String, dynamic>,
    );

    if (!apiResponse.success || apiResponse.data == null) {
      throw Exception(apiResponse.message ?? 'FAQ indisponible');
    }

    final content = apiResponse.data!['content'];
    if (content is! List) return const [];
    return content.whereType<Map<String, dynamic>>().toList(growable: false);
  }
}
