import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:opassage/core/theme/app_theme.dart';
import 'package:opassage/core/utils/location_service.dart';
import 'package:opassage/features/establishments/domain/models/establishment_location.dart';

/// Sélecteur de position GPS pour l'ajout d'un établissement.
///
/// Capture automatiquement la position GPS de l'hôte au chargement,
/// puis déduit ville/quartier par géocodage inverse (Nominatim).
/// L'hôte peut affiner la position en déplaçant la carte : un pin
/// fixe au centre de l'écran représente le point sélectionné (le
/// même principe que les sélecteurs de position Uber/Airbnb), le
/// géocodage inverse se relance à chaque arrêt de mouvement.
///
/// Retourne un [EstablishmentLocation] via context.pop(), à intégrer
/// tel quel (avec correction manuelle possible côté formulaire) dans
/// le futur écran de création d'établissement.
class LocationPickerPage extends StatefulWidget {
  const LocationPickerPage({super.key});

  @override
  State<LocationPickerPage> createState() => _LocationPickerPageState();
}

class _LocationPickerPageState extends State<LocationPickerPage> {
  final _mapController = MapController();
  final _locationService = LocationService();

  LatLng _center = LocationService.coteDivoireCenter;
  bool _isInitialized = false;
  bool _isLocating = false;
  bool _isResolvingAddress = false;
  bool _gpsUnavailable = false;

  String? _city;
  String? _neighborhood;
  String? _address;

  @override
  void initState() {
    super.initState();
    _resolveInitialPosition();
  }

  Future<void> _resolveInitialPosition() async {
    final gps = await _locationService.getCurrentPosition();
    if (!mounted) return;

    setState(() {
      _center = gps ?? LocationService.coteDivoireCenter;
      _gpsUnavailable = gps == null;
      _isInitialized = true;
    });
    _mapController.move(
      _center,
      gps != null ? 17.0 : LocationService.coteDivoireZoom,
    );

    await _reverseGeocodeCenter();
    if (!mounted || !_gpsUnavailable) return;
    _showLocationDialog(
      icon: Icons.location_disabled,
      title: 'Position GPS indisponible',
      message: 'Active la localisation pour placer précisément ton '
          'établissement, ou ajuste la position manuellement sur la carte.',
      actionLabel: 'Activer',
      onAction: Geolocator.openLocationSettings,
    );
  }

  Future<void> _reverseGeocodeCenter() async {
    setState(() => _isResolvingAddress = true);
    final result = await _locationService.reverseGeocode(_center);
    if (!mounted) return;
    setState(() {
      _isResolvingAddress = false;
      _city = result?.city;
      _neighborhood = result?.neighborhood;
      _address = result?.displayName;
    });
  }

  Future<void> _goToMyPosition() async {
    setState(() => _isLocating = true);

    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      if (!mounted) return;
      setState(() => _isLocating = false);
      _showLocationDialog(
        icon: Icons.location_disabled,
        title: 'Localisation désactivée',
        message: 'Active les services de localisation pour placer '
            'ton établissement automatiquement.',
        actionLabel: 'Activer',
        onAction: Geolocator.openLocationSettings,
      );
      return;
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (!mounted) return;

    if (permission == LocationPermission.deniedForever) {
      setState(() => _isLocating = false);
      _showLocationDialog(
        icon: Icons.location_off,
        title: 'Accès refusé définitivement',
        message: 'L\'accès à ta position a été refusé. Autorise-le '
            'dans les paramètres pour continuer.',
        actionLabel: 'Paramètres',
        onAction: Geolocator.openAppSettings,
      );
      return;
    }

    if (permission == LocationPermission.denied) {
      setState(() => _isLocating = false);
      return;
    }

    try {
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 10),
        ),
      );
      if (!mounted) return;
      final gps = LatLng(pos.latitude, pos.longitude);
      _mapController.move(gps, 17.0);
      setState(() {
        _center = gps;
        _gpsUnavailable = false;
        _isLocating = false;
      });
      await _reverseGeocodeCenter();
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLocating = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Impossible d\'obtenir ta position. Réessaie.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _showLocationDialog({
    required IconData icon,
    required String title,
    required String message,
    required String actionLabel,
    required VoidCallback onAction,
  }) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Icon(icon, color: AppColors.primary, size: 22),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          ],
        ),
        content: Text(
          message,
          style: const TextStyle(
            fontSize: 13,
            color: AppColors.textSecondary,
            height: 1.4,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child:
                const Text('Annuler', style: TextStyle(color: AppColors.grey)),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              onAction();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: AppColors.white,
              shape:
                  RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            ),
            child: Text(actionLabel,
                style: const TextStyle(fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }

  void _confirm() {
    context.pop(EstablishmentLocation(
      latitude: _center.latitude,
      longitude: _center.longitude,
      city: _city ?? '',
      neighborhood: _neighborhood ?? '',
      address: _address ?? '',
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          if (_isInitialized)
            FlutterMap(
              mapController: _mapController,
              options: MapOptions(
                initialCenter: _center,
                initialZoom: _gpsUnavailable
                    ? LocationService.coteDivoireZoom
                    : 17.0,
                onMapEvent: (event) {
                  if (event is MapEventMoveEnd) {
                    setState(() => _center = event.camera.center);
                    _reverseGeocodeCenter();
                  }
                },
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.opassage.opassage',
                ),
              ],
            )
          else
            const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            ),

          // ── Pin fixe au centre de l'écran ─────
          if (_isInitialized)
            IgnorePointer(
              child: Center(
                child: Transform.translate(
                  offset: const Offset(0, -20),
                  child: const Icon(
                    Icons.location_pin,
                    size: 44,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ),

          // ── Header ─────────────────────────────
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: () => context.pop(),
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: AppColors.white,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.15),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: const Icon(Icons.arrow_back,
                            color: AppColors.primary, size: 20),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: AppColors.white,
                          borderRadius: BorderRadius.circular(30),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.1),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: const Text(
                          'Position de l\'établissement',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // ── Bouton Ma position ─────────────────
          Positioned(
            right: 16,
            bottom: 200,
            child: FloatingActionButton.small(
              heroTag: 'establishment_my_location',
              onPressed: _isLocating ? null : _goToMyPosition,
              backgroundColor: AppColors.white,
              elevation: 4,
              child: _isLocating
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.primary,
                      ),
                    )
                  : const Icon(Icons.my_location, color: AppColors.primary),
            ),
          ),

          // ── Adresse + confirmation ─────────────
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              padding: EdgeInsets.fromLTRB(
                20,
                16,
                20,
                20 + MediaQuery.of(context).padding.bottom,
              ),
              decoration: const BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(24),
                  topRight: Radius.circular(24),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black12,
                    blurRadius: 12,
                    offset: Offset(0, -4),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Déplace la carte pour ajuster précisément la '
                    'position',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      const Icon(Icons.location_on,
                          color: AppColors.primary, size: 18),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _isResolvingAddress
                            ? const Text(
                                'Localisation en cours…',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: AppColors.textSecondary,
                                  fontStyle: FontStyle.italic,
                                ),
                              )
                            : Text(
                                (_address == null || _address!.isEmpty)
                                    ? '${_center.latitude.toStringAsFixed(5)}, '
                                        '${_center.longitude.toStringAsFixed(5)}'
                                    : _address!,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton(
                      onPressed: _isResolvingAddress ? null : _confirm,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: AppColors.accent,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        elevation: 0,
                      ),
                      child: const Text(
                        'Confirmer cette position',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
