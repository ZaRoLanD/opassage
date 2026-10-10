/// Libellés français des tags fixes proposés à l'opasseur sur l'écran
/// "Évaluer le séjour" — miroir de ReviewTagType côté backend.
const reviewTagLabels = {
  'CLEAN_AND_WELL_MAINTAINED': 'Propre et bien entretenue',
  'CORRECT_SAFE_LOCATION': 'Localisation correcte / sûre',
  'COMPLETE_AMENITIES': 'Commodité complète',
  'SMOOTH_COMMUNICATION': 'Communication fluide',
  'PROMPT_IMPECCABLE_WELCOME': 'Accueil prompt et impeccable',
  'GOOD_VALUE_FOR_MONEY': 'Bon rapport qualité/prix',
  'TOP_COMFORT_AMBIANCE': 'Top confort et ambiance',
  'ACCURATE_DESCRIPTION': 'Justesse descriptive',
  'SECURE_ENVIRONMENT': 'Environnement sécurisé',
  'OTHER': 'Autres',
};

class ReviewSuggestion {
  final String id;
  final int rating;
  final String text;

  const ReviewSuggestion({
    required this.id,
    required this.rating,
    required this.text,
  });

  factory ReviewSuggestion.fromJson(Map<String, dynamic> json) {
    return ReviewSuggestion(
      id: json['id']?.toString() ?? '',
      rating: (json['rating'] as num?)?.toInt() ?? 0,
      text: json['text']?.toString() ?? '',
    );
  }
}

class Review {
  final String id;
  final int rating;
  final List<String> tags;
  final String? comment;
  final bool exemplaryHost;
  final bool safeHost;
  final String? reviewerFirstName;
  final String establishmentId;
  final DateTime createdAt;

  const Review({
    required this.id,
    required this.rating,
    required this.tags,
    this.comment,
    required this.exemplaryHost,
    required this.safeHost,
    this.reviewerFirstName,
    required this.establishmentId,
    required this.createdAt,
  });

  factory Review.fromJson(Map<String, dynamic> json) {
    final rawTags = json['tags'];
    return Review(
      id: json['id']?.toString() ?? '',
      rating: (json['rating'] as num?)?.toInt() ?? 0,
      tags: rawTags is List
          ? rawTags.map((t) => t.toString()).toList(growable: false)
          : const [],
      comment: json['comment']?.toString(),
      exemplaryHost: json['exemplaryHost'] as bool? ?? false,
      safeHost: json['safeHost'] as bool? ?? false,
      reviewerFirstName: json['reviewerFirstName']?.toString(),
      establishmentId: json['establishmentId']?.toString() ?? '',
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '') ??
          DateTime.now(),
    );
  }
}

/// Séjour terminé sans avis — alimente l'écran "Évaluer le séjour"
/// (proposé automatiquement une fois, puis accessible depuis l'accueil).
class PendingReview {
  final String reservationId;
  final String establishmentName;
  final String roomName;
  final String? pricingType;
  final int? durationValue;
  final double totalAmount;

  const PendingReview({
    required this.reservationId,
    required this.establishmentName,
    required this.roomName,
    this.pricingType,
    this.durationValue,
    required this.totalAmount,
  });

  factory PendingReview.fromJson(Map<String, dynamic> json) {
    return PendingReview(
      reservationId: json['reservationId']?.toString() ?? '',
      establishmentName: json['establishmentName']?.toString() ?? '',
      roomName: json['roomName']?.toString() ?? '',
      pricingType: json['pricingType']?.toString(),
      durationValue: (json['durationValue'] as num?)?.toInt(),
      totalAmount: (json['totalAmount'] as num?)?.toDouble() ?? 0,
    );
  }
}
