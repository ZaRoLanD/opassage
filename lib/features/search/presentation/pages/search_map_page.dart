import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:opassage/core/router/app_router.dart';
import 'package:opassage/core/theme/app_theme.dart';
import 'package:opassage/core/widgets/app_network_image.dart';
import 'package:opassage/core/utils/location_service.dart';
import 'package:opassage/features/home/domain/models/home_room.dart';
import 'package:opassage/features/home/presentation/widgets/home_bottom_nav_bar.dart';
import 'package:opassage/features/profile/premium_subscriptions_provider.dart';
import 'package:opassage/features/search/domain/models/map_establishment.dart';
import 'package:opassage/features/search/domain/models/pricing_filter.dart';
import 'package:opassage/features/search/presentation/providers/search_notifier.dart';
import 'package:opassage/features/search/presentation/widgets/search_map_empty_state.dart';

class SearchMapPage extends ConsumerStatefulWidget {
  final String title;

  const SearchMapPage({
    super.key,
    this.title = 'Résultats de recherche',
  });

  @override
  ConsumerState<SearchMapPage> createState() => _SearchMapPageState();
}

class _SearchMapPageState extends ConsumerState<SearchMapPage> {
  final _mapController = MapController();
  final _locationService = LocationService();

  bool _isInitialized = false;
  bool _isMapReady = false;
  bool _isLocating = false;

  LatLng _center = LocationService.coteDivoireCenter;
  double _zoom = LocationService.coteDivoireZoom;

  @override
  void initState() {
    super.initState();
    _initPosition();
  }

  Future<void> _initPosition() async {
    final searchState = ref.read(searchNotifierProvider);
    final hasPreviousSearch = searchState.establishments.isNotEmpty ||
        searchState.selectedLocation != null ||
        searchState.mapCenter != null;

    // Une recherche précédente existe déjà (retour sur l'écran) : on
    // restaure sa position et ses résultats, sans la réinitialiser.
    if (hasPreviousSearch) {
      final last = await _locationService.getLastLocation();
      final center = searchState.mapCenter ?? last?.center ?? _center;
      final zoom = last?.zoom ?? 13.0;
      if (!mounted) return;
      setState(() {
        _center = center;
        _zoom = zoom;
        _isInitialized = true;
      });
      return;
    }

    // Premier affichage : positionner la carte sur la position GPS de
    // l'utilisateur et y charger automatiquement les établissements
    // correspondants.
    final gps = await _locationService.getCurrentPosition();
    final position = gps != null
        ? (center: gps, zoom: 13.0)
        : await _locationService.getInitialPosition();
    if (!mounted) return;
    setState(() {
      _center = position.center;
      _zoom = position.zoom;
      _isInitialized = true;
    });
    if (gps != null) {
      ref.read(searchNotifierProvider.notifier).searchNearMe(gps);
    }
  }

  void _onMapReady() {
    _isMapReady = true;
    final searchState = ref.read(searchNotifierProvider);
    if (searchState.establishments.any((item) => item.hasCoordinates)) {
      _fitMapToEstablishments(searchState.establishments);
      return;
    }
    _mapController.move(searchState.mapCenter ?? _center, _zoom);
  }

  void _moveMap(LatLng center, double zoom) {
    if (!_isMapReady) return;
    _mapController.move(center, zoom);
  }

  void _fitMapToEstablishments(
    List<MapEstablishment> establishments,
  ) {
    final coordinates = <LatLng>[];
    for (final establishment in establishments) {
      if (!establishment.hasCoordinates) continue;
      final coordinate = LatLng(
        establishment.latitude!,
        establishment.longitude!,
      );
      if (!coordinates.contains(coordinate)) {
        coordinates.add(coordinate);
      }
    }
    if (coordinates.isEmpty) return;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_isInitialized || !_isMapReady) return;

      if (coordinates.length == 1) {
        _mapController.move(coordinates.single, 15.0);
        return;
      }

      final screenWidth = MediaQuery.sizeOf(context).width;
      final horizontalPadding =
          (screenWidth * .22).clamp(52.0, 96.0).toDouble();
      _mapController.fitCamera(
        CameraFit.coordinates(
          coordinates: coordinates,
          padding: EdgeInsets.fromLTRB(
            horizontalPadding,
            150,
            horizontalPadding,
            110,
          ),
          maxZoom: 15,
          minZoom: 3,
        ),
      );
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
        message:
            'Activez les services de localisation pour trouver les établissements près de vous.',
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
        message:
            'L\'accès à votre position a été refusé. Autorisez-le dans les paramètres.',
        actionLabel: 'Paramètres',
        onAction: Geolocator.openAppSettings,
      );
      return;
    }

    if (permission == LocationPermission.denied) {
      setState(() => _isLocating = false);
      _showLocationDialog(
        icon: Icons.location_searching,
        title: 'Permission refusée',
        message:
            'O\'Passage a besoin de votre position pour afficher les établissements à proximité.',
        actionLabel: 'Réessayer',
        onAction: _goToMyPosition,
      );
      return;
    }

    try {
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 10),
        ),
      );
      if (!mounted) return;
      setState(() => _isLocating = false);
      final gps = LatLng(pos.latitude, pos.longitude);
      _moveMap(gps, 13.0);
      await _locationService.saveLastLocation(gps, 13.0);
      ref.read(searchNotifierProvider.notifier).searchNearMe(gps);
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLocating = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Impossible d\'obtenir votre position. Réessayez.'),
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
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20)),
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

  void _onBottomNavigationTap(int index) {
    final route = switch (index) {
      1 => AppRoutes.orders,
      2 => AppRoutes.history,
      3 => AppRoutes.favorites,
      4 => AppRoutes.profile,
      _ => AppRoutes.home,
    };
    context.go(route);
  }

  @override
  Widget build(BuildContext context) {
    final searchState = ref.watch(searchNotifierProvider);

    ref.listen<LatLng?>(
      searchNotifierProvider.select((s) => s.mapCenter),
      (_, center) {
        if (center != null) {
          _moveMap(center, 13.0);
          _locationService.saveLastLocation(center, 13.0);
        }
      },
    );

    ref.listen<List<MapEstablishment>>(
      searchNotifierProvider.select((s) => s.establishments),
      (_, establishments) => _fitMapToEstablishments(establishments),
    );

    final bottomOffset =
        searchState.selectedEstablishment != null ? 300.0 : 24.0;

    return PopScope(
      canPop: searchState.selectedEstablishment == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && searchState.selectedEstablishment != null) {
          ref.read(searchNotifierProvider.notifier).clearEstablishment();
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        bottomNavigationBar: HomeBottomNavBar(
          currentIndex: 0,
          onTap: _onBottomNavigationTap,
        ),
        body: Stack(
          children: [
            // ── Carte ─────────────────────────────
            if (_isInitialized)
              FlutterMap(
                mapController: _mapController,
                options: MapOptions(
                  initialCenter: _center,
                  initialZoom: _zoom,
                  onMapReady: _onMapReady,
                  onTap: (_, __) => ref
                      .read(searchNotifierProvider.notifier)
                      .clearEstablishment(),
                  onMapEvent: (event) async {
                    if (event is MapEventMoveEnd) {
                      setState(() {
                        _center = event.camera.center;
                        _zoom = event.camera.zoom;
                      });
                      await _locationService.saveLastLocation(
                        event.camera.center,
                        event.camera.zoom,
                      );
                    }
                  },
                ),
                children: [
                  TileLayer(
                    urlTemplate:
                        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.opassage.opassage',
                  ),
                  MarkerLayer(
                    markers: [
                      if (searchState.userPosition != null)
                        _buildUserLocationMarker(searchState.userPosition!),
                      ...searchState.establishments
                          .where((e) => e.hasCoordinates)
                          .map((e) => _buildMarker(
                                e,
                                searchState.selectedEstablishment?.id == e.id,
                              )),
                    ],
                  ),
                ],
              )
            else
              Container(
                color: const Color(0xFFE8E8E8),
                child: const Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                ),
              ),

            // ── Bouton Ma position ─────────────────
            Positioned(
              right: 16,
              bottom: bottomOffset,
              child: FloatingActionButton.small(
                heroTag: 'my_location',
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

            // ── Header ────────────────────────────
            Positioned(
              top: MediaQuery.paddingOf(context).top + 12,
              left: 16,
              right: 16,
              child: Material(
                color: AppColors.white,
                elevation: 4,
                borderRadius: BorderRadius.circular(18),
                child: SizedBox(
                  height: 56,
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.arrow_back),
                        color: AppColors.primary,
                        tooltip: 'Retour',
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          widget.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                    ],
                  ),
                ),
              ),
            ),

            if (_isInitialized && searchState.shouldShowEmptyMapResults)
              Positioned(
                top: MediaQuery.paddingOf(context).top + 82,
                left: 20,
                right: 20,
                child: SearchMapEmptyState(
                  onModifySearch: () => Navigator.of(context).pop(),
                ),
              ),

            if (searchState.selectedEstablishment != null)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: _EstablishmentBottomSheet(
                  establishment: searchState.selectedEstablishment!,
                  onClose: () => ref
                      .read(searchNotifierProvider.notifier)
                      .clearEstablishment(),
                  onViewRooms: () => context.push(
                    AppRoutes.establishmentRooms,
                    extra: searchState.selectedEstablishment,
                  ),
                ),
              ),

            // ── Suggestions ───────────────────────
            // ── Loader suggestions ────────────────
            // ── Barre résultats ───────────────────
            // ── Bottom sheet établissement ─────────
          ],
        ),
      ),
    );
  }

  Marker _buildMarker(MapEstablishment establishment, bool isSelected) {
    return Marker(
      point: LatLng(establishment.latitude!, establishment.longitude!),
      width: 200,
      height: 82,
      alignment: Alignment.bottomCenter,
      child: GestureDetector(
        onTap: () => ref
            .read(searchNotifierProvider.notifier)
            .selectEstablishment(establishment),
        child: _EstablishmentMarker(
          establishment: establishment,
          isSelected: isSelected,
        ),
      ),
    );
  }

  Marker _buildUserLocationMarker(LatLng position) {
    return Marker(
      point: position,
      width: 44,
      height: 50,
      alignment: Alignment.bottomCenter,
      child: Semantics(
        label: 'Votre position',
        child: const Icon(
          Icons.location_pin,
          color: Colors.red,
          size: 46,
          shadows: [Shadow(color: Colors.black38, blurRadius: 6)],
        ),
      ),
    );
  }
}

// ── Header ─────────────────────────────────────────

// ignore: unused_element
class _RadiusFilterButton extends StatelessWidget {
  final double? radiusKm;
  final VoidCallback onTap;

  const _RadiusFilterButton({
    required this.radiusKm,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isActive = radiusKm != null;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(30),
        child: Container(
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: 13),
          decoration: BoxDecoration(
            color: isActive ? AppColors.primary : AppColors.white,
            borderRadius: BorderRadius.circular(30),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.16),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.radar_outlined,
                color: isActive ? AppColors.accent : AppColors.primary,
                size: 20,
              ),
              const SizedBox(width: 7),
              Text(
                isActive ? '${radiusKm!.round()} km' : 'Rayon',
                style: TextStyle(
                  color: isActive ? AppColors.accent : AppColors.primary,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RadiusBottomSheet extends StatefulWidget {
  final double? currentRadiusKm;
  final ValueChanged<double?> onApply;

  const _RadiusBottomSheet({
    required this.currentRadiusKm,
    required this.onApply,
  });

  @override
  State<_RadiusBottomSheet> createState() => _RadiusBottomSheetState();
}

class _RadiusBottomSheetState extends State<_RadiusBottomSheet> {
  static const _steps = [1.0, 2.0, 5.0, 10.0, 15.0, 20.0];
  late int _index;

  @override
  void initState() {
    super.initState();
    final current = widget.currentRadiusKm ?? 2.0;
    _index = _steps.indexWhere((value) => value == current);
    if (_index == -1) _index = 1;
  }

  double get _selectedRadius => _steps[_index];

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(28),
          topRight: Radius.circular(28),
        ),
      ),
      padding: EdgeInsets.fromLTRB(
        24,
        20,
        24,
        24 + MediaQuery.of(context).padding.bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: AppColors.greyLight,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const Text(
            'Rayon de recherche',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Filtrer les chambres autour du centre de la carte',
            style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Distance',
                style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
              ),
              Text(
                '${_selectedRadius.round()} km',
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: AppColors.primary,
              inactiveTrackColor: AppColors.greyLight,
              thumbColor: AppColors.primary,
              overlayColor: AppColors.primary.withValues(alpha: 0.12),
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 10),
              trackHeight: 4,
            ),
            child: Slider(
              min: 0,
              max: (_steps.length - 1).toDouble(),
              divisions: _steps.length - 1,
              value: _index.toDouble(),
              onChanged: (value) => setState(() => _index = value.round()),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: _steps
                  .map(
                    (value) => Text(
                      '${value.round()}km',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight:
                            value == _selectedRadius ? FontWeight.w800 : null,
                        color: value == _selectedRadius
                            ? AppColors.primary
                            : AppColors.textSecondary,
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () {
                    widget.onApply(null);
                    Navigator.of(context).pop();
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primary,
                    side: const BorderSide(color: AppColors.primary),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30)),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  child: const Text(
                    'Réinitialiser',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: ElevatedButton(
                  onPressed: () {
                    widget.onApply(_selectedRadius);
                    Navigator.of(context).pop();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: AppColors.accent,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30)),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  child: const Text(
                    'Appliquer',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ignore: unused_element
class _CompactSearchHeader extends ConsumerWidget {
  final TextEditingController controller;
  final SearchState searchState;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onClear;
  final VoidCallback onBack;
  final ValueChanged<String> onFilterType;
  final ValueChanged<PricingFilter> onFilterPricing;
  final VoidCallback onBudgetTap;

  const _CompactSearchHeader({
    required this.controller,
    required this.searchState,
    required this.onSearchChanged,
    required this.onClear,
    required this.onBack,
    required this.onFilterType,
    required this.onFilterPricing,
    required this.onBudgetTap,
  });

  String get _budgetLabel {
    final max = searchState.maxBudget;
    if (max == null) return 'Budget';
    final value = max.round().toString();
    final formatted = StringBuffer();
    for (var index = 0; index < value.length; index++) {
      if (index > 0 && (value.length - index) % 3 == 0) {
        formatted.write(' ');
      }
      formatted.write(value[index]);
    }
    return '≤ ${formatted.toString()} F';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isPremium = ref.watch(isOpasseurPremiumProvider);
    return Container(
      decoration: BoxDecoration(
        color: isPremium ? AppColors.accent : AppColors.primary,
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(18),
          bottomRight: Radius.circular(18),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.15),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
          child: Column(
            children: [
              Row(
                children: [
                  IconButton(
                    onPressed: onBack,
                    tooltip: 'Modifier la recherche',
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.white.withValues(alpha: 0.15),
                      foregroundColor:
                          isPremium ? AppColors.primary : AppColors.white,
                    ),
                    icon: const Icon(Icons.arrow_back, size: 20),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Container(
                      height: 44,
                      decoration: BoxDecoration(
                        color: AppColors.white,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: TextField(
                        controller: controller,
                        onChanged: onSearchChanged,
                        textInputAction: TextInputAction.search,
                        decoration: InputDecoration(
                          border: InputBorder.none,
                          contentPadding:
                              const EdgeInsets.symmetric(vertical: 11),
                          hintText: 'Ville ou commune',
                          hintStyle: const TextStyle(
                            color: AppColors.grey,
                            fontSize: 13,
                          ),
                          prefixIcon: const Icon(
                            Icons.search,
                            color: AppColors.primary,
                            size: 20,
                          ),
                          suffixIcon: controller.text.isEmpty
                              ? null
                              : IconButton(
                                  onPressed: onClear,
                                  tooltip: 'Effacer',
                                  icon: const Icon(
                                    Icons.close,
                                    color: AppColors.grey,
                                    size: 18,
                                  ),
                                ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    onPressed: onBack,
                    tooltip: 'Tous les critères',
                    style: IconButton.styleFrom(
                      backgroundColor:
                          isPremium ? AppColors.primary : AppColors.accent,
                      foregroundColor:
                          isPremium ? AppColors.accent : AppColors.primary,
                    ),
                    icon: const Icon(Icons.tune, size: 20),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              _MapFilterGroup(
                label: 'Lieu',
                children: [
                  _HeaderChip(
                    label: 'Hôtel',
                    icon: Icons.apartment_outlined,
                    selected: searchState.selectedType == 'HOTEL',
                    onTap: () => onFilterType('HOTEL'),
                  ),
                  const SizedBox(width: 8),
                  _HeaderChip(
                    label: 'Résidence',
                    icon: Icons.home_work_outlined,
                    selected: searchState.selectedType == 'RESIDENCE_MEUBLEE',
                    onTap: () => onFilterType('RESIDENCE_MEUBLEE'),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              _MapFilterGroup(
                label: 'Séjour',
                children: [
                  ...PricingFilter.values.map(
                    (filter) => Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: _HeaderChip(
                        label: switch (filter) {
                          PricingFilter.repos => 'À l’heure',
                          PricingFilter.halfDay => 'Demi-journée',
                          PricingFilter.courtLong => 'Court / long séjour',
                        },
                        icon: filter.icon,
                        selected: searchState.pricingFilter == filter,
                        onTap: () => onFilterPricing(filter),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              _MapFilterGroup(
                label: 'Budget',
                children: [
                  _HeaderChip(
                    label: _budgetLabel,
                    icon: Icons.payments_outlined,
                    selected: searchState.hasBudgetFilter,
                    onTap: onBudgetTap,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Conservé pour les composants de filtre historiques utilisés par la carte.
// ignore: unused_element
class _SearchHeader extends StatelessWidget {
  final TextEditingController controller;
  final bool showSuggestions;
  final SearchState searchState;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onClear;
  final VoidCallback onBack;
  final ValueChanged<String> onFilterType;
  final ValueChanged<PricingFilter> onFilterPricing;
  final VoidCallback onBudgetTap;

  const _SearchHeader({
    required this.controller,
    required this.showSuggestions,
    required this.searchState,
    required this.onSearchChanged,
    required this.onClear,
    required this.onBack,
    required this.onFilterType,
    required this.onFilterPricing,
    required this.onBudgetTap,
  });

  String _budgetLabel() {
    final min = searchState.minBudget;
    final max = searchState.maxBudget;
    if (min == null && max == null) return 'Budget';
    final fMin = min != null ? _fmt(min) : '0';
    final fMax = max != null ? _fmt(max) : '∞';
    return '$fMin – $fMax';
  }

  String _fmt(double v) {
    final s = v.round().toString();
    final buf = StringBuffer();
    for (int i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) buf.write(' ');
      buf.write(s[i]);
    }
    return buf.toString();
  }

  @override
  Widget build(BuildContext context) {
    final hasBudget = searchState.hasBudgetFilter;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(24),
          bottomRight: Radius.circular(24),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.15),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Titre ──────────────────────────
              Row(
                children: [
                  GestureDetector(
                    onTap: onBack,
                    child: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.15),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.arrow_back,
                          color: AppColors.white, size: 20),
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Text(
                    'Rechercher',
                    style: TextStyle(
                      color: AppColors.accent,
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // ── Barre de recherche ──────────────
              Container(
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(30),
                ),
                child: TextField(
                  controller: controller,
                  onChanged: onSearchChanged,
                  decoration: InputDecoration(
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 12),
                    hintText: 'Ville ou quartier...',
                    hintStyle:
                        const TextStyle(color: AppColors.grey, fontSize: 14),
                    prefixIcon:
                        const Icon(Icons.search, color: AppColors.primary),
                    suffixIcon: controller.text.isNotEmpty
                        ? IconButton(
                            icon:
                                const Icon(Icons.clear, color: AppColors.grey),
                            onPressed: onClear,
                          )
                        : null,
                  ),
                ),
              ),
              const SizedBox(height: 10),

              // ── Ligne 1 : type établissement ────
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _HeaderChip(
                      label: 'Hôtel',
                      icon: Icons.grid_view_rounded,
                      selected: searchState.selectedType == 'HOTEL',
                      onTap: () => onFilterType('HOTEL'),
                    ),
                    const SizedBox(width: 8),
                    _HeaderChip(
                      label: 'Résidence',
                      icon: Icons.home_outlined,
                      selected: searchState.selectedType == 'RESIDENCE_MEUBLEE',
                      onTap: () => onFilterType('RESIDENCE_MEUBLEE'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),

              // ── Ligne 2 : pricingType + budget ──
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    ...PricingFilter.values.map((f) => Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: _HeaderChip(
                            label: f.label,
                            icon: f.icon,
                            selected: searchState.pricingFilter == f,
                            onTap: () => onFilterPricing(f),
                          ),
                        )),
                    // ── Chip budget ───────────────
                    _HeaderChip(
                      label: _budgetLabel(),
                      icon: Icons.payments_outlined,
                      selected: hasBudget,
                      trailing: const Icon(Icons.keyboard_arrow_down,
                          color: Colors.white, size: 14),
                      onTap: onBudgetTap,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MapFilterGroup extends ConsumerWidget {
  final String label;
  final List<Widget> children;

  const _MapFilterGroup({
    required this.label,
    required this.children,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isPremium = ref.watch(isOpasseurPremiumProvider);
    return Row(
      children: [
        SizedBox(
          width: 54,
          child: Text(
            label,
            style: TextStyle(
              color: isPremium
                  ? AppColors.primary.withValues(alpha: 0.8)
                  : AppColors.white.withValues(alpha: 0.72),
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(children: children),
          ),
        ),
      ],
    );
  }
}

class _HeaderChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;
  final Widget? trailing;

  const _HeaderChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: AppColors.primary,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected
                ? AppColors.accent
                : AppColors.white.withValues(alpha: 0.35),
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              color: selected ? AppColors.accent : AppColors.white,
              size: 15,
            ),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                color: selected ? AppColors.accent : AppColors.white,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (trailing != null) ...[
              const SizedBox(width: 2),
              trailing!,
            ],
          ],
        ),
      ),
    );
  }
}

// ── Budget BottomSheet ─────────────────────────────

class _BudgetBottomSheet extends StatefulWidget {
  final List<HomeRoom> allRooms;
  final double? currentMax;
  final void Function(double? min, double? max) onApply;

  const _BudgetBottomSheet({
    required this.allRooms,
    required this.currentMax,
    required this.onApply,
  });

  @override
  State<_BudgetBottomSheet> createState() => _BudgetBottomSheetState();
}

class _BudgetBottomSheetState extends State<_BudgetBottomSheet> {
  // Intervalles fixes — le dernier (100 000) = illimité
  static const _steps = [
    3000.0,
    5000.0,
    7000.0,
    10000.0,
    15000.0,
    20000.0,
    30000.0,
    50000.0,
    100000.0,
  ];

  late int _index;

  @override
  void initState() {
    super.initState();
    if (widget.currentMax == null) {
      _index = _steps.length - 1; // illimité par défaut
    } else {
      _index = _steps.indexWhere((s) => s >= widget.currentMax!);
      if (_index == -1) _index = _steps.length - 1;
    }
  }

  bool get _isUnlimited => _index == _steps.length - 1;
  double get _selectedMax => _steps[_index];

  String _fmt(double v) {
    final s = v.round().toString();
    final buf = StringBuffer();
    for (int i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) buf.write(' ');
      buf.write(s[i]);
    }
    return '${buf.toString()} FCFA';
  }

  int _countInBudget() {
    if (_isUnlimited) return widget.allRooms.length;
    return widget.allRooms.where((r) {
      final best = _bestPrice(r);
      return best <= _selectedMax;
    }).length;
  }

  double _bestPrice(HomeRoom r) {
    final w = r.weekdayPrice ?? double.infinity;
    final e = r.weekendPrice ?? double.infinity;
    return w < e ? w : e;
  }

  @override
  Widget build(BuildContext context) {
    final inBudget = _countInBudget();

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(28),
          topRight: Radius.circular(28),
        ),
      ),
      padding: EdgeInsets.fromLTRB(
          24, 20, 24, 24 + MediaQuery.of(context).padding.bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Poignée
          Center(
            child: Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: AppColors.greyLight,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),

          // Titre
          const Text(
            'Budget maximum',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '$inBudget chambre${inBudget > 1 ? 's' : ''} dans ce budget',
            style:
                const TextStyle(fontSize: 13, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 24),

          // ── Fourchette sélectionnée ────────────
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                '0 FCFA',
                style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
              ),
              Text(
                _isUnlimited ? 'Illimité' : _fmt(_selectedMax),
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // ── Slider ────────────────────────────
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: AppColors.primary,
              inactiveTrackColor: AppColors.greyLight,
              thumbColor: AppColors.primary,
              overlayColor: AppColors.primary.withValues(alpha: 0.12),
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 10),
              trackHeight: 4,
            ),
            child: Slider(
              min: 0,
              max: (_steps.length - 1).toDouble(),
              divisions: _steps.length - 1,
              value: _index.toDouble(),
              onChanged: (v) => setState(() => _index = v.round()),
            ),
          ),

          // ── Labels des intervalles ─────────────
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: List.generate(_steps.length, (i) {
                final isSelected = _index == i;
                final isLast = i == _steps.length - 1;
                return Text(
                  isLast ? '+' : '${(_steps[i] / 1000).round()}k',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w400,
                    color: isSelected
                        ? AppColors.primary
                        : AppColors.textSecondary,
                  ),
                );
              }),
            ),
          ),

          const SizedBox(height: 24),

          // ── Boutons ────────────────────────────
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () {
                    widget.onApply(null, null);
                    Navigator.of(context).pop();
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primary,
                    side: const BorderSide(color: AppColors.primary),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30)),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  child: const Text('Réinitialiser',
                      style: TextStyle(fontWeight: FontWeight.w600)),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: ElevatedButton(
                  onPressed: () {
                    final applyMax = _isUnlimited ? null : _selectedMax;
                    widget.onApply(null, applyMax);
                    Navigator.of(context).pop();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: AppColors.accent,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30)),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  child: const Text(
                    'Appliquer',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ── Marqueur carte ────────────────────────────────

class _EstablishmentMarker extends StatelessWidget {
  final MapEstablishment establishment;
  final bool isSelected;

  const _EstablishmentMarker({
    required this.establishment,
    required this.isSelected,
  });

  @override
  Widget build(BuildContext context) {
    final price = establishment.minWeekendPriceLabel.isNotEmpty
        ? establishment.minWeekendPriceLabel
        : establishment.minPriceLabel;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(40),
            border: Border.all(
              color: AppColors.primary,
              width: isSelected ? 2.5 : 1.8,
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.primary
                    .withValues(alpha: isSelected ? 0.35 : 0.18),
                blurRadius: isSelected ? 14 : 7,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.primary, width: 2),
                ),
                child: ClipOval(
                  child: AppNetworkImage(
                    imageUrl: establishment.coverPhotoUrl,
                    width: 42,
                    height: 42,
                    fallback: _PlaceholderAvatar(type: establishment.type),
                  ),
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      establishment.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                        color: AppColors.primary,
                        height: 1.1,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      price,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                        height: 1.1,
                      ),
                    ),
                    Text(
                      establishment.neighborhood.isEmpty
                          ? establishment.city
                          : establishment.neighborhood,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 10,
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w500,
                        height: 1.2,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 2),
            ],
          ),
        ),
        CustomPaint(
          size: const Size(18, 14),
          painter: _ArrowPainter(
            color: AppColors.white,
            borderColor: AppColors.primary,
            borderWidth: isSelected ? 2.5 : 1.8,
          ),
        ),
      ],
    );
  }
}

class _ArrowPainter extends CustomPainter {
  final Color color;
  final Color borderColor;
  final double borderWidth;

  const _ArrowPainter({
    required this.color,
    required this.borderColor,
    required this.borderWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;

    final borderPaint = Paint()
      ..color = borderColor
      ..style = PaintingStyle.fill;
    final borderPath = ui.Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(cx, size.height)
      ..close();
    canvas.drawPath(borderPath, borderPaint);

    const inset = 1.5;
    final fillPaint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    final ratio = (size.height - inset) / size.height;
    final fillPath = ui.Path()
      ..moveTo(inset, 0)
      ..lineTo(size.width - inset, 0)
      ..lineTo(cx, size.height * ratio)
      ..close();
    canvas.drawPath(fillPath, fillPaint);
  }

  @override
  bool shouldRepaint(_ArrowPainter old) =>
      old.color != color ||
      old.borderColor != borderColor ||
      old.borderWidth != borderWidth;
}

class _PlaceholderAvatar extends StatelessWidget {
  final String type;
  const _PlaceholderAvatar({required this.type});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.primary.withValues(alpha: 0.1),
      child: Center(
        child: Icon(
          type == 'HOTEL' ? Icons.hotel : Icons.home_work_outlined,
          color: AppColors.primary.withValues(alpha: 0.5),
          size: 22,
        ),
      ),
    );
  }
}

// ── Barre résultats ────────────────────────────────

// ignore: unused_element
class _ResultsBar extends StatelessWidget {
  final SearchState searchState;
  const _ResultsBar({required this.searchState});

  @override
  Widget build(BuildContext context) {
    final total = searchState.establishments.length;
    final withCoords =
        searchState.establishments.where((e) => e.hasCoordinates).length;

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
      decoration: const BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(20),
          topRight: Radius.circular(20),
        ),
        boxShadow: [
          BoxShadow(
              color: Colors.black12, blurRadius: 8, offset: Offset(0, -2)),
        ],
      ),
      child: searchState.isLoadingRooms
          ? const Center(
              child: SizedBox(
                height: 20,
                width: 20,
                child: CircularProgressIndicator(
                    strokeWidth: 2, color: AppColors.primary),
              ),
            )
          : Row(
              children: [
                const Icon(Icons.apartment, color: AppColors.primary, size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    total == 0
                        ? 'Aucun établissement pour ces critères'
                        : withCoords == 0
                            ? '$total établissement${total > 1 ? 's' : ''} trouvé${total > 1 ? 's' : ''} (positions GPS non disponibles)'
                            : '$withCoords marqueur${withCoords > 1 ? 's' : ''} sur la carte — appuyez pour voir',
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

// ── Bottom sheet établissement ─────────────────────

class _EstablishmentBottomSheet extends StatelessWidget {
  final MapEstablishment establishment;
  final VoidCallback onClose;
  final VoidCallback onViewRooms;

  const _EstablishmentBottomSheet({
    required this.establishment,
    required this.onClose,
    required this.onViewRooms,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(24),
          topRight: Radius.circular(24),
        ),
        boxShadow: [
          BoxShadow(
              color: Colors.black12, blurRadius: 12, offset: Offset(0, -4)),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Center(
            child: Container(
              margin: const EdgeInsets.only(top: 12, bottom: 4),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.greyLight,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 8, 0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        establishment.name,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        establishment.typeLabel,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: onClose,
                  icon:
                      const Icon(Icons.close, color: AppColors.grey, size: 20),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: Row(
              children: [
                const Icon(Icons.location_on_outlined,
                    size: 14, color: AppColors.textSecondary),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    '${establishment.neighborhood}, ${establishment.city}',
                    style: const TextStyle(
                        fontSize: 12, color: AppColors.textSecondary),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 12),
                const Icon(Icons.hotel_outlined,
                    size: 14, color: AppColors.textSecondary),
                const SizedBox(width: 4),
                Text(
                  '${establishment.roomCount} chambre${establishment.roomCount > 1 ? 's' : ''}',
                  style: const TextStyle(
                      fontSize: 12, color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
          if (establishment.mapPriceLabel.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Row(
                children: [
                  const Text('À partir de ',
                      style: TextStyle(
                          fontSize: 13, color: AppColors.textSecondary)),
                  Text(
                    establishment.mapPriceLabel,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: onViewRooms,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: AppColors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30)),
                  elevation: 0,
                ),
                child: const Text(
                  'Voir les chambres',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
