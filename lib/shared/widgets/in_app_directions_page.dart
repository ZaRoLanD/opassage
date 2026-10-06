import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:opassage/core/theme/app_theme.dart';
import 'package:opassage/features/profile/premium_subscriptions_provider.dart';
import 'package:url_launcher/url_launcher.dart';

class InAppDirectionsPage extends ConsumerStatefulWidget {
  final LatLng destination;
  final String title;

  const InAppDirectionsPage({
    super.key,
    required this.destination,
    required this.title,
  });

  @override
  ConsumerState<InAppDirectionsPage> createState() =>
      InAppDirectionsPageState();
}

class InAppDirectionsPageState extends ConsumerState<InAppDirectionsPage> {
  LatLng? _currentPosition;
  List<LatLng> _routePoints = const [];
  double? _routeDistanceKm;
  double? _routeDurationMinutes;
  bool _isLoadingPosition = true;
  bool _isLoadingRoute = false;
  String? _positionError;
  String? _routeError;

  @override
  void initState() {
    super.initState();
    _loadCurrentPosition();
  }

  Future<void> _loadCurrentPosition() async {
    setState(() {
      _isLoadingPosition = true;
      _positionError = null;
      _routeError = null;
    });

    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        if (!mounted) return;
        setState(() {
          _positionError = 'Position actuelle indisponible';
          _isLoadingPosition = false;
        });
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );
      if (!mounted) return;
      final current = LatLng(position.latitude, position.longitude);
      setState(() {
        _currentPosition = current;
        _isLoadingPosition = false;
      });
      await _loadRoute(current);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _positionError = 'Impossible de recuperer votre position';
        _isLoadingPosition = false;
      });
    }
  }

  Future<void> _loadRoute(LatLng current) async {
    setState(() {
      _isLoadingRoute = true;
      _routeError = null;
      _routePoints = <LatLng>[current, widget.destination];
      _routeDistanceKm = null;
      _routeDurationMinutes = null;
    });

    final url = 'https://router.project-osrm.org/route/v1/driving/'
        '${current.longitude},${current.latitude};'
        '${widget.destination.longitude},${widget.destination.latitude}'
        '?overview=full&geometries=geojson&alternatives=false&steps=false';

    try {
      final response = await Dio().get<Map<String, dynamic>>(url);
      final routes = response.data?['routes'];
      if (routes is! List || routes.isEmpty) {
        throw const FormatException('No route');
      }

      final route = routes.first as Map<String, dynamic>;
      final geometry = route['geometry'];
      final coordinates =
          geometry is Map<String, dynamic> ? geometry['coordinates'] : null;
      if (coordinates is! List) {
        throw const FormatException('No coordinates');
      }

      final points = coordinates
          .whereType<List>()
          .where((coordinate) => coordinate.length >= 2)
          .map(
            (coordinate) => LatLng(
              (coordinate[1] as num).toDouble(),
              (coordinate[0] as num).toDouble(),
            ),
          )
          .toList(growable: false);

      if (!mounted) return;
      setState(() {
        _routePoints =
            points.isEmpty ? <LatLng>[current, widget.destination] : points;
        final rawDistance = (route['distance'] as num?)?.toDouble();
        final rawDuration = (route['duration'] as num?)?.toDouble();
        _routeDistanceKm = rawDistance == null ? null : rawDistance / 1000;
        _routeDurationMinutes = rawDuration == null ? null : rawDuration / 60;
        _isLoadingRoute = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _routeError =
            'Itineraire routier indisponible, orientation directe affichee.';
        _routePoints = <LatLng>[current, widget.destination];
        _isLoadingRoute = false;
      });
    }
  }

  Future<void> _openInGoogleMaps() async {
    final destination = widget.destination;
    final uri = Uri.parse(
      'https://www.google.com/maps/dir/?api=1&destination=${destination.latitude},${destination.longitude}&travelmode=driving',
    );
    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Impossible d'ouvrir Google Maps")),
      );
    }
  }

  double? get _directDistanceKm {
    final current = _currentPosition;
    if (current == null) return null;
    return const Distance().as(
      LengthUnit.Kilometer,
      current,
      widget.destination,
    );
  }

  LatLng get _initialCenter {
    final current = _currentPosition;
    if (current == null) return widget.destination;
    return LatLng(
      (current.latitude + widget.destination.latitude) / 2,
      (current.longitude + widget.destination.longitude) / 2,
    );
  }

  String _routeSummary() {
    if (_isLoadingPosition) return 'Recherche de votre position...';
    if (_isLoadingRoute) return 'Calcul du meilleur itineraire...';
    final distance = _routeDistanceKm ?? _directDistanceKm;
    if (distance != null) {
      final duration = _routeDurationMinutes;
      if (duration != null) {
        return 'Distance : ${distance.toStringAsFixed(1)} km - ${duration.round()} min environ';
      }
      return 'Distance approximative : ${distance.toStringAsFixed(1)} km';
    }
    return _positionError ?? 'Position actuelle indisponible';
  }

  @override
  Widget build(BuildContext context) {
    final isPremium = ref.watch(isOpasseurPremiumProvider);
    final current = _currentPosition;
    final routePoints = _routePoints.isNotEmpty
        ? _routePoints
        : current == null
            ? <LatLng>[]
            : <LatLng>[current, widget.destination];

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: isPremium ? AppColors.accent : AppColors.primary,
        foregroundColor: isPremium ? AppColors.primary : AppColors.white,
        title: const Text('Itineraire'),
      ),
      body: Stack(
        children: [
          FlutterMap(
            options: MapOptions(
              initialCenter: _initialCenter,
              initialZoom: current == null ? 15 : 13,
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.opassage.app',
              ),
              if (routePoints.isNotEmpty)
                PolylineLayer(
                  polylines: [
                    Polyline(
                      points: routePoints,
                      color: AppColors.primary,
                      strokeWidth: 5,
                    ),
                  ],
                ),
              MarkerLayer(
                markers: [
                  if (current != null)
                    Marker(
                      point: current,
                      width: 44,
                      height: 44,
                      child: Container(
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.16),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.my_location,
                          color: AppColors.primary,
                          size: 30,
                        ),
                      ),
                    ),
                  Marker(
                    point: widget.destination,
                    width: 48,
                    height: 48,
                    child: const Icon(
                      Icons.location_on,
                      color: Colors.red,
                      size: 44,
                    ),
                  ),
                ],
              ),
            ],
          ),
          Positioned(
            left: 16,
            right: 16,
            bottom: 20 + MediaQuery.of(context).padding.bottom,
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(14),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x26000000),
                    blurRadius: 18,
                    offset: Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.title,
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _routeSummary(),
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (_routeError != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      _routeError!,
                      style: TextStyle(
                        color: Colors.red.shade700,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _openInGoogleMaps,
                      icon: const Icon(Icons.navigation_outlined),
                      label: const Text('Ouvrir dans Google Maps'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: AppColors.accent,
                      ),
                    ),
                  ),
                  if (!_isLoadingPosition && current == null) ...[
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: _loadCurrentPosition,
                        icon: const Icon(Icons.my_location),
                        label: const Text('Autoriser ma position'),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
