/// Chambre sponsorisée affichée à une position donnée sur l'accueil
/// opasseur ("Les plus accueillants"), pour le mois en cours.
class ActiveSponsorship {
  final int position;
  final String roomId;
  final String roomName;
  final String? roomCoverPhotoUrl;
  final String establishmentId;
  final String establishmentName;
  final String establishmentType;
  final String city;
  final String neighborhood;
  final String? pricingType;
  final int? durationValue;
  final String? startTime;
  final String? endTime;
  final double? weekdayPrice;
  final double? averageRating;
  final int reviewCount;

  const ActiveSponsorship({
    required this.position,
    required this.roomId,
    required this.roomName,
    this.roomCoverPhotoUrl,
    required this.establishmentId,
    required this.establishmentName,
    required this.establishmentType,
    required this.city,
    required this.neighborhood,
    this.pricingType,
    this.durationValue,
    this.startTime,
    this.endTime,
    this.weekdayPrice,
    this.averageRating,
    this.reviewCount = 0,
  });
}
