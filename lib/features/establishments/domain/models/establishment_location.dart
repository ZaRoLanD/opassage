/// Résultat du sélecteur de position GPS pour la création d'un
/// établissement : coordonnées + ville/quartier déduits par
/// géocodage inverse (Nominatim), à confirmer/corriger par l'hôte
/// dans le formulaire de création.
class EstablishmentLocation {
  final double latitude;
  final double longitude;
  final String city;
  final String neighborhood;
  final String address;

  const EstablishmentLocation({
    required this.latitude,
    required this.longitude,
    required this.city,
    required this.neighborhood,
    required this.address,
  });
}
