import 'package:dio/dio.dart';
import 'package:opassage/shared/models/api_response.dart';

class ReviewRemoteDatasource {
  final Dio _dio;

  ReviewRemoteDatasource(this._dio);

  Future<List<Map<String, dynamic>>> getSuggestions(int rating) async {
    final response = await _dio.get(
      '/reviews/suggestions',
      queryParameters: {'rating': rating},
    );
    final body = response.data as Map<String, dynamic>;
    if (body['success'] != true) {
      throw Exception(
          body['message'] as String? ?? 'Propositions indisponibles');
    }
    final data = body['data'];
    if (data is! List) return const [];
    return data.whereType<Map<String, dynamic>>().toList(growable: false);
  }

  Future<List<Map<String, dynamic>>> getHostGuestSuggestions(int rating) async {
    final response = await _dio.get(
      '/host-reviews/suggestions',
      queryParameters: {'rating': rating},
    );
    final body = response.data as Map<String, dynamic>;
    if (body['success'] != true) {
      throw Exception(
          body['message'] as String? ?? 'Propositions indisponibles');
    }
    final data = body['data'];
    if (data is! List) return const [];
    return data.whereType<Map<String, dynamic>>().toList(growable: false);
  }

  Future<Map<String, dynamic>> createReview(
      Map<String, dynamic> payload) async {
    final response = await _dio.post('/reviews', data: payload);
    final apiResponse = ApiResponse<Map<String, dynamic>>.fromJson(
      response.data as Map<String, dynamic>,
      (json) => json as Map<String, dynamic>,
    );
    if (!apiResponse.success || apiResponse.data == null) {
      throw Exception(apiResponse.message ?? "Échec de l'envoi de l'avis");
    }
    return apiResponse.data!;
  }

  /// Renvoie null si aucun séjour terminé n'est en attente d'avis —
  /// ce n'est pas une erreur, `success` reste true avec `data` vide.
  Future<Map<String, dynamic>?> getPending() async {
    final response = await _dio.get('/reviews/pending');
    final body = response.data as Map<String, dynamic>;
    if (body['success'] != true) {
      throw Exception(body['message'] as String? ?? 'Statut indisponible');
    }
    return body['data'] as Map<String, dynamic>?;
  }

  Future<List<Map<String, dynamic>>> getEstablishmentReviews(
    String establishmentId, {
    int page = 0,
    int size = 20,
  }) async {
    final response = await _dio.get(
      '/establishments/$establishmentId/reviews',
      queryParameters: {'page': page, 'size': size},
    );
    final apiResponse = ApiResponse<Map<String, dynamic>>.fromJson(
      response.data as Map<String, dynamic>,
      (json) => json as Map<String, dynamic>,
    );
    if (!apiResponse.success || apiResponse.data == null) {
      throw Exception(apiResponse.message ?? 'Avis indisponibles');
    }
    final content = apiResponse.data!['content'];
    if (content is! List) return const [];
    return content.whereType<Map<String, dynamic>>().toList(growable: false);
  }
}
