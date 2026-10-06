import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:opassage/core/router/app_router.dart';
import 'package:opassage/core/theme/app_theme.dart';
import 'package:opassage/core/utils/image_url.dart';
import 'package:opassage/core/widgets/app_network_image.dart';
import 'package:opassage/features/home/presentation/widgets/room_card.dart';
import 'package:opassage/features/home/presentation/widgets/popular_rooms_section.dart';
import 'package:opassage/features/profile/premium_subscriptions_provider.dart';
import 'package:opassage/features/search/domain/models/location.dart';
import 'package:opassage/features/search/domain/models/map_establishment.dart';
import 'package:opassage/features/search/domain/models/pricing_filter.dart';
import 'package:opassage/features/search/presentation/providers/search_notifier.dart';
import 'package:opassage/features/search/presentation/widgets/search_map_empty_state.dart';

class SearchPage extends ConsumerStatefulWidget {
  final String? initialType;

  const SearchPage({super.key, this.initialType});

  @override
  ConsumerState<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends ConsumerState<SearchPage> {
  static const _minimumBudget = 2000.0;
  static const _radiusOptions = [2.0, 5.0, 10.0, 15.0, 20.0];
  static const _budgetOptions = <double?>[
    5000,
    10000,
    15000,
    25000,
    50000,
    null,
  ];

  final _budgetController = TextEditingController();
  final _communeController = TextEditingController();
  Timer? _communeDebounce;
  Location? _selectedLocation;
  LatLng? _userPosition;
  String? _type;
  PricingFilter? _pricing;
  double? _maxBudget;
  double _radiusKm = 5;
  int? _minimumRoomCount;
  bool _isSubmitting = false;
  bool _isInitializing = false;
  String? _completedCommuneQuery;

  bool get _isCriteriaSearch => widget.initialType != null;

  bool get _hasInvalidBudgetInput {
    final value = _budgetController.text.trim();
    if (value.isEmpty) return false;
    final amount = double.tryParse(value.replaceAll(' ', ''));
    return amount == null || amount < _minimumBudget;
  }

  @override
  void initState() {
    super.initState();
    final current = ref.read(searchNotifierProvider);
    _type = widget.initialType;
    _pricing = _isCriteriaSearch ? null : current.pricingFilter;
    _maxBudget = _isCriteriaSearch ? null : current.maxBudget;
    _radiusKm = current.radiusKm ?? 5;
    if (_maxBudget != null) {
      _budgetController.text = _maxBudget!.round().toString();
    }
    if (_isCriteriaSearch) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _loadNearbyPreview());
    }
  }

  @override
  void dispose() {
    _communeDebounce?.cancel();
    _communeController.dispose();
    _budgetController.dispose();
    super.dispose();
  }

  void _selectBudget(double? budget) {
    setState(() {
      _maxBudget = budget;
      _budgetController.text = budget?.round().toString() ?? '';
    });
  }

  void _onBudgetChanged(String value) {
    final amount = double.tryParse(value.replaceAll(' ', ''));
    setState(() => _maxBudget = amount != null && amount > 0 ? amount : null);
  }

  Future<void> _loadNearbyPreview() async {
    if (_isInitializing) return;
    setState(() => _isInitializing = true);
    final locationService = ref.read(locationServiceProvider);
    final position = await locationService.getCurrentPosition();
    if (!mounted) return;
    if (position == null) {
      setState(() => _isInitializing = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Activez la localisation pour afficher les établissements proches.',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final area = await locationService.reverseGeocode(position);
    if (!mounted) return;
    if (area != null) {
      _selectedLocation = Location(
        city: area.city,
        neighborhood: area.neighborhood,
        displayName: area.neighborhood.isEmpty ? area.city : area.neighborhood,
        latitude: position.latitude,
        longitude: position.longitude,
      );
      _communeController.text = _selectedLocation!.displayName;
    }
    _userPosition = position;
    await ref.read(searchNotifierProvider.notifier).searchWithCriteria(
          nearMePosition: position,
          type: _type,
          radiusKm: _radiusKm,
        );
    if (mounted) setState(() => _isInitializing = false);
  }

  Future<void> _openEstablishmentRooms(
    MapEstablishment establishment,
  ) async {
    final pricingFilter = ref.read(searchNotifierProvider).pricingFilter;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => _EstablishmentRoomsSheet(
        establishment: establishment,
        pricingFilter: pricingFilter,
        onRoomTap: (roomId) {
          Navigator.of(sheetContext).pop();
          context.push(AppRoutes.roomDetailPath(roomId), extra: pricingFilter);
        },
      ),
    );
  }

  void _onCommuneChanged(String value) {
    if (_selectedLocation?.displayName != value) _selectedLocation = null;
    _communeDebounce?.cancel();
    setState(() => _completedCommuneQuery = null);
    final query = value.trim();
    _communeDebounce = Timer(const Duration(milliseconds: 350), () async {
      final completed = await ref
          .read(searchNotifierProvider.notifier)
          .searchLocations(query);
      if (!mounted || _communeController.text.trim() != query) return;
      setState(() => _completedCommuneQuery = completed ? query : null);
    });
  }

  void _selectLocation(Location location) {
    setState(() {
      _selectedLocation = location;
      _communeController.text = location.displayName;
      _completedCommuneQuery = null;
    });
    ref.read(searchNotifierProvider.notifier).clearSuggestions();
    FocusScope.of(context).unfocus();
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;

    if (_hasInvalidBudgetInput) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Le montant minimum est de 2 000 F CFA.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    if (_isCriteriaSearch &&
        _communeController.text.trim().isNotEmpty &&
        _selectedLocation == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Sélectionne une commune parmi les propositions.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);
    final notifier = ref.read(searchNotifierProvider.notifier);

    final position = _userPosition ??
        await ref.read(locationServiceProvider).getCurrentPosition();
    if (position == null) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Activez la localisation et autorisez O’Passage à y accéder.',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    if (_isCriteriaSearch && _selectedLocation != null) {
      await notifier.searchWithCriteria(
        location: _selectedLocation,
        userPosition: position,
        type: _type,
        pricingFilter: _pricing,
        maxBudget: _maxBudget,
        minimumRoomCount:
            _type == 'RESIDENCE_MEUBLEE' ? _minimumRoomCount : null,
      );
    } else {
      await notifier.searchWithCriteria(
        nearMePosition: position,
        type: _type,
        pricingFilter: _pricing,
        maxBudget: _maxBudget,
        radiusKm: _radiusKm,
      );
    }

    if (!mounted) return;
    setState(() => _isSubmitting = false);
    final error = ref.read(searchNotifierProvider).error;
    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error),
          behavior: SnackBarBehavior.floating,
          action: SnackBarAction(
            label: 'Réessayer',
            onPressed: _submit,
          ),
        ),
      );
      return;
    }
    context.push(
      AppRoutes.searchMap,
      extra: _isCriteriaSearch
          ? 'Résultats de recherche'
          : 'Rechercher près de moi',
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isCriteriaSearch) return _buildCriteriaPage(context);
    return _buildNearbyPage(context);
  }

  Widget _buildNearbyPage(BuildContext context) {
    final isPremium = ref.watch(isOpasseurPremiumProvider);
    return Scaffold(
      backgroundColor: const Color(0xFFF8F7FB),
      appBar: AppBar(
        backgroundColor: isPremium ? AppColors.accent : const Color(0xFFF8F7FB),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          onPressed: () => context.goBack(AppRoutes.home),
          icon: const Icon(Icons.arrow_back, color: AppColors.primary),
          tooltip: 'Retour',
        ),
        title: Text(
          'Rechercher près de moi',
          style: TextStyle(
            color: isPremium ? AppColors.primary : AppColors.textPrimary,
            fontSize: 21,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      body: ListView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          const _SectionTitle(
            title: 'Rayon de recherche',
            subtitle: 'Autour de votre position actuelle',
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _radiusOptions
                .map(
                  (radius) => _SelectionChip(
                    label: '${radius.round()} km',
                    selected: _radiusKm == radius,
                    onTap: () => setState(() => _radiusKm = radius),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 28),
          const _SectionTitle(
            title: 'Que recherchez-vous ?',
            subtitle: 'Vous pouvez aussi afficher les deux',
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _ChoiceTile(
                  label: 'Hôtel',
                  icon: Icons.apartment_outlined,
                  selected: _type == 'HOTEL',
                  onTap: () =>
                      setState(() => _type = _type == 'HOTEL' ? null : 'HOTEL'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _ChoiceTile(
                  label: 'Résidence',
                  icon: Icons.home_work_outlined,
                  selected: _type == 'RESIDENCE_MEUBLEE',
                  onTap: () => setState(
                    () => _type = _type == 'RESIDENCE_MEUBLEE'
                        ? null
                        : 'RESIDENCE_MEUBLEE',
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 28),
          const _SectionTitle(
            title: 'Quel type de séjour ?',
            subtitle: 'Choisissez la formule qui vous convient',
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: PricingFilter.values
                .map(
                  (pricing) => _StayChoice(
                    label: _pricingLabel(pricing),
                    icon: pricing.icon,
                    selected: _pricing == pricing,
                    onTap: () => setState(
                      () => _pricing = _pricing == pricing ? null : pricing,
                    ),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 28),
          const _SectionTitle(
            title: 'Votre budget maximum',
            subtitle: 'Prix par formule de séjour',
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _budgetOptions
                .map(
                  (budget) => _SelectionChip(
                    label: budget == null
                        ? 'Sans limite'
                        : '≤ ${_formatAmount(budget)}',
                    selected: _maxBudget == budget,
                    onTap: () => _selectBudget(budget),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _budgetController,
            onChanged: _onBudgetChanged,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: InputDecoration(
              hintText: 'Saisir un montant',
              helperText: 'Minimum 2 000 F CFA',
              errorText: _hasInvalidBudgetInput
                  ? 'Le montant doit être au moins de 2 000 F CFA'
                  : null,
              suffixText: 'F CFA',
              prefixIcon: const Icon(
                Icons.payments_outlined,
                color: AppColors.primary,
              ),
              filled: true,
              fillColor: AppColors.white,
              border: _fieldBorder(AppColors.greyLight),
              enabledBorder: _fieldBorder(AppColors.greyLight),
              focusedBorder: _fieldBorder(AppColors.primary, width: 1.5),
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(20, 10, 20, 16),
        child: SizedBox(
          height: 52,
          child: ElevatedButton.icon(
            onPressed: _isSubmitting ? null : _submit,
            icon: _isSubmitting
                ? const SizedBox(
                    width: 19,
                    height: 19,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.accent,
                    ),
                  )
                : const Icon(Icons.map_outlined),
            label: Text(
              _isSubmitting ? 'Recherche en cours...' : 'Afficher sur la carte',
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: AppColors.accent,
              disabledBackgroundColor:
                  AppColors.primary.withValues(alpha: 0.75),
              disabledForegroundColor: AppColors.accent,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              textStyle: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCriteriaPage(BuildContext context) {
    final searchState = ref.watch(searchNotifierProvider);
    final title = _type == 'HOTEL' ? 'Hôtels' : 'Résidences';
    final center =
        searchState.mapCenter ?? _userPosition ?? const LatLng(7.5400, -5.5471);

    return Scaffold(
      backgroundColor: AppColors.white,
      body: ListView(
        padding: EdgeInsets.zero,
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        children: [
          SizedBox(
            height: MediaQuery.sizeOf(context).height * 0.28,
            child: Stack(
              children: [
                Positioned.fill(
                  child: _NearbyPreviewMap(
                    center: center,
                    userPosition: searchState.userPosition ?? _userPosition,
                    establishments: searchState.establishments,
                    isLoading: _isInitializing || searchState.isLoadingRooms,
                    showEmptyState: searchState.shouldShowEmptyMapResults,
                    onEstablishmentTap: _openEstablishmentRooms,
                  ),
                ),
                Positioned(
                  top: MediaQuery.paddingOf(context).top + 8,
                  left: 16,
                  child: Material(
                    color: AppColors.white,
                    elevation: 4,
                    shape: const CircleBorder(),
                    child: IconButton(
                      onPressed: () => context.pop(),
                      icon: const Icon(Icons.arrow_back),
                      color: AppColors.primary,
                      tooltip: 'Retour',
                    ),
                  ),
                ),
              ],
            ),
          ),
          Transform.translate(
            offset: const Offset(0, -28),
            child: Container(
              padding: const EdgeInsets.fromLTRB(20, 28, 20, 8),
              decoration: const BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(38)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 2),
                  const Text(
                    'Affine ta recherche pour réserver',
                    style: TextStyle(
                      color: AppColors.primary,
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 22),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: const [
                      PricingFilter.repos,
                      PricingFilter.halfDay,
                      PricingFilter.courtLong,
                    ]
                        .map(
                          (pricing) => _StayChoice(
                            label: _pricingLabel(pricing),
                            icon: pricing.icon,
                            selected: _pricing == pricing,
                            onTap: () => setState(() => _pricing =
                                _pricing == pricing ? null : pricing),
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: 22),
                  const _SectionTitle(
                    title: 'Commune',
                    subtitle: 'Choisissez votre zone de séjour',
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _communeController,
                    onChanged: _onCommuneChanged,
                    decoration: InputDecoration(
                      hintText: 'Ex. Marcory, Cocody',
                      prefixIcon: const Icon(
                        Icons.location_on_outlined,
                        color: AppColors.primary,
                      ),
                      filled: true,
                      fillColor: const Color(0xFFF8F7FB),
                      border: _fieldBorder(AppColors.greyLight),
                      enabledBorder: _fieldBorder(AppColors.greyLight),
                      focusedBorder:
                          _fieldBorder(AppColors.primary, width: 1.5),
                    ),
                  ),
                  if (searchState.suggestions.isNotEmpty)
                    Container(
                      constraints: const BoxConstraints(maxHeight: 180),
                      margin: const EdgeInsets.only(top: 6),
                      decoration: BoxDecoration(
                        color: AppColors.white,
                        border: Border.all(color: AppColors.greyLight),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: ListView.builder(
                        shrinkWrap: true,
                        padding: EdgeInsets.zero,
                        itemCount: searchState.suggestions.length,
                        itemBuilder: (_, index) {
                          final location = searchState.suggestions[index];
                          return ListTile(
                            dense: true,
                            title: Text(location.displayName),
                            onTap: () => _selectLocation(location),
                          );
                        },
                      ),
                    ),
                  if (_completedCommuneQuery != null &&
                      !searchState.isLoadingSuggestions &&
                      searchState.suggestions.isEmpty &&
                      _selectedLocation == null)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        'Aucune commune trouvée pour « $_completedCommuneQuery ».',
                        style: const TextStyle(
                          color: Colors.red,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  const SizedBox(height: 20),
                  const _SectionTitle(
                    title: 'Budget',
                    subtitle: 'Choisissez ou saisissez un montant',
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _budgetOptions
                        .map(
                          (budget) => _SelectionChip(
                            label: budget == null
                                ? 'Sans limite'
                                : _formatAmount(budget),
                            selected: _maxBudget == budget,
                            onTap: () => _selectBudget(budget),
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _budgetController,
                    onChanged: _onBudgetChanged,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: InputDecoration(
                      hintText: 'Saisir un montant',
                      helperText: 'Minimum 2 000 F CFA',
                      errorText: _hasInvalidBudgetInput
                          ? 'Le montant doit être au moins de 2 000 F CFA'
                          : null,
                      suffixText: 'F CFA',
                      prefixIcon: const Icon(
                        Icons.payments_outlined,
                        color: AppColors.primary,
                      ),
                      filled: true,
                      fillColor: const Color(0xFFF8F7FB),
                      border: _fieldBorder(AppColors.greyLight),
                      enabledBorder: _fieldBorder(AppColors.greyLight),
                      focusedBorder:
                          _fieldBorder(AppColors.primary, width: 1.5),
                    ),
                  ),
                  if (_type == 'RESIDENCE_MEUBLEE') ...[
                    const SizedBox(height: 20),
                    const _SectionTitle(
                      title: 'Nombre de pièces',
                      subtitle: 'Nombre minimal souhaité',
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: [1, 2, 3, 4]
                          .map(
                            (count) => _SelectionChip(
                              label: count == 4 ? '4+' : '$count',
                              selected: _minimumRoomCount == count,
                              onTap: () => setState(() => _minimumRoomCount =
                                  _minimumRoomCount == count ? null : count),
                            ),
                          )
                          .toList(),
                    ),
                  ],
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton.icon(
                      onPressed: _isSubmitting ? null : _submit,
                      icon: _isSubmitting
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppColors.accent,
                              ),
                            )
                          : const Icon(Icons.search),
                      label: Text(
                        _isSubmitting ? 'Recherche...' : 'Rechercher',
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: AppColors.accent,
                        textStyle: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(28),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 28),
                  const PopularRoomsSection(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  OutlineInputBorder _fieldBorder(Color color, {double width = 1}) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: BorderSide(color: color, width: width),
    );
  }

  static String _pricingLabel(PricingFilter pricing) {
    return switch (pricing) {
      PricingFilter.repos => 'Repos / Dayuse',
      PricingFilter.halfDay => 'Demi-journée',
      PricingFilter.courtLong => 'Court / long séjour',
    };
  }

  static String _formatAmount(double amount) {
    final value = amount.round().toString();
    final result = StringBuffer();
    for (var index = 0; index < value.length; index++) {
      if (index > 0 && (value.length - index) % 3 == 0) {
        result.write(' ');
      }
      result.write(value[index]);
    }
    return '${result.toString()} F';
  }
}

class _NearbyPreviewMap extends StatefulWidget {
  final LatLng center;
  final LatLng? userPosition;
  final List<MapEstablishment> establishments;
  final bool isLoading;
  final bool showEmptyState;
  final ValueChanged<MapEstablishment> onEstablishmentTap;

  const _NearbyPreviewMap({
    required this.center,
    required this.userPosition,
    required this.establishments,
    required this.isLoading,
    required this.showEmptyState,
    required this.onEstablishmentTap,
  });

  @override
  State<_NearbyPreviewMap> createState() => _NearbyPreviewMapState();
}

class _NearbyPreviewMapState extends State<_NearbyPreviewMap> {
  final _mapController = MapController();
  bool _isMapReady = false;

  @override
  void didUpdateWidget(covariant _NearbyPreviewMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.center != widget.center ||
        !identical(oldWidget.establishments, widget.establishments)) {
      _scheduleCameraUpdate();
    }
  }

  void _onMapReady() {
    _isMapReady = true;
    _scheduleCameraUpdate();
  }

  void _scheduleCameraUpdate() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_isMapReady) return;
      final coordinates = widget.establishments
          .where((establishment) => establishment.hasCoordinates)
          .map(
            (establishment) =>
                LatLng(establishment.latitude!, establishment.longitude!),
          )
          .toSet()
          .toList(growable: false);

      if (coordinates.isEmpty) {
        _mapController.move(widget.center, 13);
      } else if (coordinates.length == 1) {
        _mapController.move(coordinates.single, 15);
      } else {
        _mapController.fitCamera(
          CameraFit.coordinates(
            coordinates: coordinates,
            padding: const EdgeInsets.fromLTRB(44, 54, 44, 44),
            maxZoom: 15,
            minZoom: 3,
          ),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        FlutterMap(
          mapController: _mapController,
          options: MapOptions(
            initialCenter: widget.center,
            initialZoom: 13,
            onMapReady: _onMapReady,
          ),
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'com.opassage.opassage',
            ),
            MarkerLayer(
              markers: [
                if (widget.userPosition != null)
                  _userMarker(widget.userPosition!),
                ...widget.establishments
                    .where((establishment) => establishment.hasCoordinates)
                    .take(6)
                    .map(_establishmentMarker),
              ],
            ),
          ],
        ),
        if (widget.isLoading)
          const Positioned.fill(
            child: ColoredBox(
              color: Color(0x33000000),
              child: Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              ),
            ),
          ),
        if (!widget.isLoading && widget.showEmptyState)
          const Positioned(
            left: 16,
            right: 16,
            bottom: 18,
            child: SearchMapEmptyState(compact: true),
          ),
      ],
    );
  }

  Marker _establishmentMarker(MapEstablishment establishment) {
    final imageUrl = ImageUrl.resolve(establishment.coverPhotoUrl);
    return Marker(
      point: LatLng(establishment.latitude!, establishment.longitude!),
      width: 158,
      height: 58,
      child: Semantics(
        button: true,
        label: 'Voir les chambres de ${establishment.name}',
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => widget.onEstablishmentTap(establishment),
          child: Container(
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: AppColors.primary, width: 1.3),
              boxShadow: const [
                BoxShadow(color: Colors.black26, blurRadius: 5),
              ],
            ),
            child: Row(
              children: [
                ClipOval(
                  child: SizedBox(
                    width: 42,
                    height: 42,
                    child: AppNetworkImage(
                      imageUrl: imageUrl,
                      width: 42,
                      height: 42,
                      fallback: _markerPlaceholder(establishment.type),
                    ),
                  ),
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        establishment.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      Text(
                        establishment.neighborhood.isEmpty
                            ? establishment.city
                            : establishment.neighborhood,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 9,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Marker _userMarker(LatLng position) {
    return Marker(
      point: position,
      width: 42,
      height: 48,
      alignment: Alignment.bottomCenter,
      child: Semantics(
        label: 'Votre position',
        child: const Icon(
          Icons.location_pin,
          color: Colors.red,
          size: 44,
          shadows: [Shadow(color: Colors.black38, blurRadius: 6)],
        ),
      ),
    );
  }

  Widget _markerPlaceholder(String type) {
    return ColoredBox(
      color: AppColors.primaryLight,
      child: Icon(
        type == 'HOTEL' ? Icons.hotel : Icons.home_work_outlined,
        color: AppColors.primary,
        size: 20,
      ),
    );
  }
}

class _EstablishmentRoomsSheet extends StatelessWidget {
  final MapEstablishment establishment;
  final PricingFilter? pricingFilter;
  final ValueChanged<String> onRoomTap;

  const _EstablishmentRoomsSheet({
    required this.establishment,
    required this.pricingFilter,
    required this.onRoomTap,
  });

  @override
  Widget build(BuildContext context) {
    final rooms = establishment.roomsForFilter(pricingFilter);

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.72,
      minChildSize: 0.42,
      maxChildSize: 0.92,
      builder: (context, scrollController) => Container(
        decoration: const BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: CustomScrollView(
          controller: scrollController,
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 10, 12, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 42,
                        height: 4,
                        margin: const EdgeInsets.only(bottom: 14),
                        decoration: BoxDecoration(
                          color: AppColors.greyLight,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                establishment.name,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: AppColors.primary,
                                  fontSize: 20,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                '${establishment.typeLabel} · ${establishment.neighborhood.isEmpty ? establishment.city : establishment.neighborhood}',
                                style: const TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.of(context).pop(),
                          tooltip: 'Fermer',
                          icon: const Icon(
                            Icons.close,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${rooms.length} chambre${rooms.length > 1 ? 's' : ''} disponible${rooms.length > 1 ? 's' : ''}',
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Divider(height: 1, color: AppColors.greyLight),
                  ],
                ),
              ),
            ),
            if (rooms.isEmpty)
              const SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: Text(
                    'Aucune chambre disponible pour cet établissement.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.textSecondary),
                  ),
                ),
              )
            else
              SliverPadding(
                padding: EdgeInsets.fromLTRB(
                  16,
                  12,
                  16,
                  20 + MediaQuery.paddingOf(context).bottom,
                ),
                sliver: SliverGrid(
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 220,
                    mainAxisExtent: 250,
                    crossAxisSpacing: 14,
                    mainAxisSpacing: 16,
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (context, index) => RoomCard(
                      room: rooms[index],
                      onTap: () => onRoomTap(rooms[index].roomId),
                    ),
                    childCount: rooms.length,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;
  final String subtitle;

  const _SectionTitle({required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontSize: 17,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          subtitle,
          style: const TextStyle(
            color: AppColors.textSecondary,
            fontSize: 12,
          ),
        ),
      ],
    );
  }
}

class _ChoiceTile extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _ChoiceTile({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        height: 74,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : AppColors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.accent, width: 1.5),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: 25,
              color: selected ? AppColors.accent : AppColors.primary,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                maxLines: 2,
                style: TextStyle(
                  color: selected ? AppColors.accent : AppColors.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            if (selected)
              const Icon(
                Icons.check_circle,
                size: 18,
                color: AppColors.accent,
              ),
          ],
        ),
      ),
    );
  }
}

class _StayChoice extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _StayChoice({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(24),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : AppColors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.accent,
            width: 1.5,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 23,
              color: selected ? AppColors.accent : AppColors.primary,
            ),
            const SizedBox(width: 9),
            Text(
              label,
              style: TextStyle(
                color: selected ? AppColors.accent : AppColors.primary,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SelectionChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _SelectionChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      selectedColor: AppColors.primary,
      backgroundColor: AppColors.primary,
      side: BorderSide(
        color: selected
            ? AppColors.accent
            : AppColors.white.withValues(alpha: 0.35),
        width: selected ? 1.5 : 1,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(7)),
      labelStyle: TextStyle(
        color: selected ? AppColors.accent : AppColors.white,
        fontSize: 12,
        fontWeight: FontWeight.w700,
      ),
      showCheckmark: false,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
    );
  }
}
