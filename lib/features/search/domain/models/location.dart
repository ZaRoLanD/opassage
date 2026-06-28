class Location {
  final String city;
  final String neighborhood;
  final String displayName;
  final double? latitude;
  final double? longitude;

  const Location({
    required this.city,
    required this.neighborhood,
    required this.displayName,
    this.latitude,
    this.longitude,
  });

  bool get hasCoordinates => latitude != null && longitude != null;
}
