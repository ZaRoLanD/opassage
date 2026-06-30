/// Représente une erreur HTTP retournée par le backend O'Passage.
class ApiException implements Exception {
  final int? statusCode;
  final String message;

  const ApiException({
    this.statusCode,
    required this.message,
  });

  /// Erreurs métier connues du backend
  bool get isUnauthorized => statusCode == 401;
  bool get isForbidden => statusCode == 403;
  bool get isNotFound => statusCode == 404;
  bool get isServerError => statusCode != null && statusCode! >= 500;

  @override
  String toString() => 'ApiException($statusCode): $message';
}
