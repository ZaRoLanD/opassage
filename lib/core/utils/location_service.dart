import 'package:dio/dio.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Service de localisation avec ordre de priorité :
/// 1. Dernière zone consultée (SharedPreferences)
/// 2. Position GPS (si permission accordée)
/// 3. Vue générale Côte d'Ivoire
class LocationService {
  static const _lastLatKey = 'last_map_lat';
  static const _lastLngKey = 'last_map_lng';
  static const _lastZoomKey = 'last_map_zoom';

  // Centre géographique approx. de la Côte d'Ivoire
  static const _coteDivoireCenter = LatLng(7.5400, -5.5471);
  static const _coteDivoireZoom = 6.5;

  // ── Dernière zone ────────────────────────────────

  Future<void> saveLastLocation(LatLng position, double zoom) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_lastLatKey, position.latitude);
    await prefs.setDouble(_lastLngKey, position.longitude);
    await prefs.setDouble(_lastZoomKey, zoom);
  }

  Future<({LatLng center, double zoom})?> getLastLocation() async {
    final prefs = await SharedPreferences.getInstance();
    final lat = prefs.getDouble(_lastLatKey);
    final lng = prefs.getDouble(_lastLngKey);
    final zoom = prefs.getDouble(_lastZoomKey);
    if (lat == null || lng == null) return null;
    return (center: LatLng(lat, lng), zoom: zoom ?? 13.0);
  }

  // ── GPS ──────────────────────────────────────────

  Future<LatLng?> getCurrentPosition() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) return null;

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) return null;
      }
      if (permission == LocationPermission.deniedForever) return null;

      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 8),
        ),
      );
      return LatLng(pos.latitude, pos.longitude);
    } catch (_) {
      return null;
    }
  }

  // ── Point d'entrée principal ─────────────────────

  /// Retourne le centre et zoom selon la priorité :
  /// 1. Dernière zone → 2. GPS → 3. Côte d'Ivoire
  Future<({LatLng center, double zoom})> getInitialPosition() async {
    // Priorité 1 — dernière zone consultée
    final last = await getLastLocation();
    if (last != null) return last;

    // Priorité 2 — position GPS
    final gps = await getCurrentPosition();
    if (gps != null) return (center: gps, zoom: 13.0);

    // Priorité 3 — vue générale Côte d'Ivoire
    return (center: _coteDivoireCenter, zoom: _coteDivoireZoom);
  }

  static LatLng get coteDivoireCenter => _coteDivoireCenter;
  static double get coteDivoireZoom => _coteDivoireZoom;

  // ── Géocodage Nominatim ──────────────────────────

  /// Géocodage inverse : coordonnées → ville + quartier via Nominatim.
  /// Retourne null en cas d'erreur.
  Future<({String city, String neighborhood, String displayName})?> reverseGeocode(LatLng position) async {
    try {
      final dio = Dio();
      final response = await dio.get(
        'https://nominatim.openstreetmap.org/reverse',
        queryParameters: {
          'lat': position.latitude,
          'lon': position.longitude,
          'format': 'json',
          'zoom': 14, // niveau quartier
          'addressdetails': 1,
        },
        options: Options(
          headers: {'User-Agent': 'OPassage/1.0'},
          receiveTimeout: const Duration(seconds: 8),
        ),
      );

      final data = response.data as Map<String, dynamic>;
      final address = data['address'] as Map<String, dynamic>? ?? {};

      // Nominatim peut retourner city, town, village, suburb selon le zoom
      final city = (address['city'] ??
              address['town'] ??
              address['village'] ??
              address['county'] ??
              '') as String;

      final neighborhood = (address['suburb'] ??
              address['quarter'] ??
              address['neighbourhood'] ??
              city) as String;

      final display = data['display_name'] as String? ?? '$city, Côte d\'Ivoire';

      return (city: city, neighborhood: neighborhood, displayName: display);
    } catch (_) {
      return null;
    }
  }

  /// Convertit un nom de lieu en coordonnées via OpenStreetMap Nominatim.
  /// Retourne null si introuvable ou en cas d'erreur réseau.
  Future<LatLng?> geocodeByName(String displayName) async {
    try {
      final dio = Dio();
      final response = await dio.get(
        'https://nominatim.openstreetmap.org/search',
        queryParameters: {
          'q': displayName,
          'format': 'json',
          'limit': 1,
          'countrycodes': 'ci', // Restreint à la Côte d'Ivoire
        },
        options: Options(
          headers: {'User-Agent': 'OPassage/1.0'},
          receiveTimeout: const Duration(seconds: 8),
        ),
      );

      final results = response.data as List<dynamic>;
      if (results.isEmpty) return null;

      final first = results.first as Map<String, dynamic>;
      return LatLng(
        double.parse(first['lat'] as String),
        double.parse(first['lon'] as String),
      );
    } catch (_) {
      return null;
    }
  }
}