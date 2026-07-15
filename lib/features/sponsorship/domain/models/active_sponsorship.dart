/// Chambre sponsorisée affichée à une position donnée sur l'accueil
/// opasseur ("Les plus accueillants"), pour le mois en cours.
class ActiveSponsorship {
  final int position;
  final String roomId;
  final String roomName;
  final String? roomCoverPhotoUrl;
  final String establishmentName;
  final String city;
  final String neighborhood;

  const ActiveSponsorship({
    required this.position,
    required this.roomId,
    required this.roomName,
    this.roomCoverPhotoUrl,
    required this.establishmentName,
    required this.city,
    required this.neighborhood,
  });
}
