/// Modèle domaine représentant une chambre affichée sur la Home.
/// Ne dépend pas du JSON — découplé du DTO.
class HomeRoom {
  final String roomId;
  final String roomName;
  final String establishmentId;
  final String establishmentName;
  final String establishmentType;
  final String city;
  final String neighborhood;
  final String? coverPhotoUrl;
  final String? establishmentCoverPhotoUrl;
  final String? pricingType;
  final int? durationValue;
  final String? startTime;
  final String? endTime;
  final double? weekdayPrice;
  final double? weekendPrice;
  final bool isExpress;
  final int capacity;
  final double? establishmentLatitude;
  final double? establishmentLongitude;

  const HomeRoom({
    required this.roomId,
    required this.roomName,
    required this.establishmentId,
    required this.establishmentName,
    required this.establishmentType,
    required this.city,
    required this.neighborhood,
    this.coverPhotoUrl,
    this.establishmentCoverPhotoUrl,
    this.pricingType,
    this.durationValue,
    this.startTime,
    this.endTime,
    this.weekdayPrice,
    this.weekendPrice,
    this.isExpress = false,
    this.capacity = 1,
    this.establishmentLatitude,
    this.establishmentLongitude,
  });

  /// Prix affiché — toujours weekdayPrice pour SHORT_STAY
  double? get displayPrice => weekdayPrice;

  /// Label du type d'établissement en français
  String get typeLabel =>
      establishmentType == 'HOTEL' ? 'Hôtel' : 'Résidence meublée';

  /// Remplace localhost par l'IP réelle du backend
  /// pour que les images fonctionnent sur téléphone physique
  String? coverPhotoUrlFor(String baseUrl) {
    if (coverPhotoUrl == null) return null;
    return coverPhotoUrl!.replaceFirst(
      RegExp(r'http://localhost:\d+'),
      baseUrl,
    );
  }
}
