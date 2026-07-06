import 'package:dio/dio.dart';
import 'package:opassage/shared/models/api_response.dart';

class PromoCodeRemoteDatasource {
  final Dio _dio;

  PromoCodeRemoteDatasource(this._dio);

  Future<List<Map<String, dynamic>>> getMyPromoCodes({
    int page = 0,
    int size = 50,
  }) async {
    final response = await _dio.get(
      '/promocodes/my',
      queryParameters: {'page': page, 'size': size},
    );

    final apiResponse = ApiResponse<Map<String, dynamic>>.fromJson(
      response.data as Map<String, dynamic>,
      (json) => json as Map<String, dynamic>,
    );

    if (!apiResponse.success || apiResponse.data == null) {
      throw Exception(apiResponse.message ?? 'Codes promo indisponibles');
    }

    final content = apiResponse.data!['content'];
    if (content is! List) return const [];

    return content.whereType<Map<String, dynamic>>().toList(growable: false);
  }

  /// Historique des utilisations de codes promo de l'utilisateur.
  Future<List<Map<String, dynamic>>> getMyHistory({
    int page = 0,
    int size = 50,
  }) async {
    final response = await _dio.get(
      '/promocodes/my/history',
      queryParameters: {'page': page, 'size': size},
    );

    final apiResponse = ApiResponse<Map<String, dynamic>>.fromJson(
      response.data as Map<String, dynamic>,
      (json) => json as Map<String, dynamic>,
    );

    if (!apiResponse.success || apiResponse.data == null) {
      throw Exception(apiResponse.message ?? 'Historique indisponible');
    }

    final content = apiResponse.data!['content'];
    if (content is! List) return const [];

    return content.whereType<Map<String, dynamic>>().toList(growable: false);
  }

  /// Vérifie un code contre un montant à payer et retourne le montant
  /// réellement applicable (calculé côté serveur : solde restant,
  /// plafond, limites d'usage). Ne consomme rien.
  Future<Map<String, dynamic>> validateCode({
    required String code,
    required double amountToPay,
  }) async {
    final response = await _dio.post(
      '/promocodes/validate',
      data: {'code': code, 'amountToPay': amountToPay},
    );

    final apiResponse = ApiResponse<Map<String, dynamic>>.fromJson(
      response.data as Map<String, dynamic>,
      (json) => json as Map<String, dynamic>,
    );

    if (!apiResponse.success || apiResponse.data == null) {
      throw Exception(apiResponse.message ?? 'Validation impossible');
    }

    return apiResponse.data!;
  }

  /// Consulte un code promo saisi manuellement (solde/réduction,
  /// expiration) SANS l'ajouter au compte — la plateforme n'expose pas
  /// d'endpoint de "réclamation" pour les codes FIXED_PUBLIC/PERCENTAGE.
  Future<Map<String, dynamic>> previewCode(String code) async {
    final response = await _dio.get('/promocodes/preview/$code');

    final apiResponse = ApiResponse<Map<String, dynamic>>.fromJson(
      response.data as Map<String, dynamic>,
      (json) => json as Map<String, dynamic>,
    );

    if (!apiResponse.success || apiResponse.data == null) {
      throw Exception(apiResponse.message ?? 'Code promo introuvable');
    }

    return apiResponse.data!;
  }
}
