import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:dio/dio.dart';
import 'package:opassage/core/api/dio_provider.dart';
import 'package:opassage/core/utils/location_service.dart';
import 'package:opassage/features/home/data/datasource/home_remote_datasource.dart';
import 'package:opassage/features/home/domain/models/home_room.dart';
import 'package:opassage/features/search/data/datasource/search_remote_datasource.dart';
import 'package:opassage/features/search/data/repository/search_repository.dart';
import 'package:opassage/features/search/domain/models/location.dart';
import 'package:opassage/features/search/domain/models/map_establishment.dart';
import 'package:opassage/features/search/domain/models/pricing_filter.dart';

// ── State ────────────────────────────────────────

class SearchState {
  final List<Location> suggestions;
  final List<HomeRoom> allRooms; // chambres brutes, non filtrées
  final List<MapEstablishment> establishments; // après filtres
  final bool isLoadingSuggestions;
  final bool isLoadingRooms;
  final String? selectedType;
  final Location? selectedLocation;
  final MapEstablishment? selectedEstablishment;
  final LatLng? mapCenter;
  final LatLng? userPosition;
  final String? error;

  // Filtres carte
  final PricingFilter? pricingFilter;
  final double? minBudget;
  final double? maxBudget;
  final LatLng? radiusCenter;
  final double? radiusKm;
  final int? minimumRoomCount;

  const SearchState({
    this.suggestions = const [],
    this.allRooms = const [],
    this.establishments = const [],
    this.isLoadingSuggestions = false,
    this.isLoadingRooms = false,
    this.selectedType,
    this.selectedLocation,
    this.selectedEstablishment,
    this.mapCenter,
    this.userPosition,
    this.error,
    this.pricingFilter,
    this.minBudget,
    this.maxBudget,
    this.radiusCenter,
    this.radiusKm,
    this.minimumRoomCount,
  });

  /// Prix minimum parmi toutes les chambres chargées (pour borner le slider)
  double get absoluteMinPrice {
    if (allRooms.isEmpty) return 0;
    return allRooms.map((r) => _minPrice(r)).reduce((a, b) => a < b ? a : b);
  }

  /// Prix maximum parmi toutes les chambres chargées (pour borner le slider)
  double get absoluteMaxPrice {
    if (allRooms.isEmpty) return 100000;
    return allRooms.map((r) => _maxPrice(r)).reduce((a, b) => a > b ? a : b);
  }

  static double _minPrice(HomeRoom r) {
    final w = r.weekdayPrice ?? double.infinity;
    final e = r.weekendPrice ?? double.infinity;
    return w < e ? w : e;
  }

  static double _maxPrice(HomeRoom r) {
    final w = r.weekdayPrice ?? 0;
    final e = r.weekendPrice ?? 0;
    return w > e ? w : e;
  }

  bool get hasBudgetFilter => minBudget != null || maxBudget != null;
  bool get hasRadiusFilter => radiusCenter != null && radiusKm != null;
  bool get shouldShowEmptyMapResults =>
      !isLoadingRooms &&
      error == null &&
      establishments.isEmpty &&
      (selectedLocation != null || mapCenter != null || radiusCenter != null);

  SearchState copyWith({
    List<Location>? suggestions,
    List<HomeRoom>? allRooms,
    List<MapEstablishment>? establishments,
    bool? isLoadingSuggestions,
    bool? isLoadingRooms,
    String? selectedType,
    Location? selectedLocation,
    MapEstablishment? selectedEstablishment,
    LatLng? mapCenter,
    LatLng? userPosition,
    String? error,
    PricingFilter? pricingFilter,
    double? minBudget,
    double? maxBudget,
    LatLng? radiusCenter,
    double? radiusKm,
    int? minimumRoomCount,
    bool clearSuggestions = false,
    bool clearError = false,
    bool clearType = false,
    bool clearLocation = false,
    bool clearEstablishment = false,
    bool clearPricingFilter = false,
    bool clearBudget = false,
    bool clearRadius = false,
    bool clearMinimumRoomCount = false,
  }) {
    return SearchState(
      suggestions: clearSuggestions ? [] : suggestions ?? this.suggestions,
      allRooms: allRooms ?? this.allRooms,
      establishments: establishments ?? this.establishments,
      isLoadingSuggestions: isLoadingSuggestions ?? this.isLoadingSuggestions,
      isLoadingRooms: isLoadingRooms ?? this.isLoadingRooms,
      selectedType: clearType ? null : selectedType ?? this.selectedType,
      selectedLocation:
          clearLocation ? null : selectedLocation ?? this.selectedLocation,
      selectedEstablishment: clearEstablishment
          ? null
          : selectedEstablishment ?? this.selectedEstablishment,
      mapCenter: mapCenter ?? this.mapCenter,
      userPosition: userPosition ?? this.userPosition,
      error: clearError ? null : error ?? this.error,
      pricingFilter:
          clearPricingFilter ? null : pricingFilter ?? this.pricingFilter,
      minBudget: clearBudget ? null : minBudget ?? this.minBudget,
      maxBudget: clearBudget ? null : maxBudget ?? this.maxBudget,
      radiusCenter: clearRadius ? null : radiusCenter ?? this.radiusCenter,
      radiusKm: clearRadius ? null : radiusKm ?? this.radiusKm,
      minimumRoomCount: clearMinimumRoomCount
          ? null
          : minimumRoomCount ?? this.minimumRoomCount,
    );
  }
}

// ── Providers ────────────────────────────────────

final searchDatasourceProvider = Provider<SearchRemoteDatasource>((ref) {
  return SearchRemoteDatasource(ref.watch(dioProvider));
});

final homeDatasourceForSearchProvider = Provider<HomeRemoteDatasource>((ref) {
  return HomeRemoteDatasource(ref.watch(dioProvider));
});

final searchRepositoryProvider = Provider<SearchRepository>((ref) {
  return SearchRepository(
    ref.watch(searchDatasourceProvider),
    ref.watch(homeDatasourceForSearchProvider),
  );
});

final locationServiceProvider = Provider<LocationService>((ref) {
  return LocationService();
});

final searchNotifierProvider =
    StateNotifierProvider<SearchNotifier, SearchState>((ref) {
  return SearchNotifier(
    ref.watch(searchRepositoryProvider),
    ref.watch(locationServiceProvider),
  );
});

// ── Notifier ─────────────────────────────────────

class SearchNotifier extends StateNotifier<SearchState> {
  final SearchRepository _repository;
  final LocationService _locationService;
  int _suggestionsRequestId = 0;
  int _roomsRequestId = 0;

  SearchNotifier(this._repository, this._locationService)
      : super(const SearchState());

  // ── Autocomplétion ────────────────────────────

  Future<bool> searchLocations(String query) async {
    if (query.trim().length < 2) {
      _suggestionsRequestId++;
      state = state.copyWith(
        clearSuggestions: true,
        isLoadingSuggestions: false,
      );
      return false;
    }
    final requestId = ++_suggestionsRequestId;
    state = state.copyWith(isLoadingSuggestions: true);
    try {
      final suggestions = await _repository.searchLocations(query);
      if (requestId != _suggestionsRequestId) return false;
      state = state.copyWith(
        suggestions: suggestions,
        isLoadingSuggestions: false,
      );
      return true;
    } catch (_) {
      if (requestId != _suggestionsRequestId) return false;
      state = state.copyWith(
        isLoadingSuggestions: false,
        clearSuggestions: true,
      );
      return false;
    }
  }

  // ── Sélection d'une localisation ─────────────

  Future<void> selectLocation(Location location) async {
    _suggestionsRequestId++;
    final requestId = ++_roomsRequestId;
    state = state.copyWith(
      selectedLocation: location,
      clearSuggestions: true,
      clearEstablishment: true,
      clearRadius: true,
      isLoadingRooms: true,
      clearError: true,
    );

    final coordsFuture = location.hasCoordinates
        ? Future.value(LatLng(location.latitude!, location.longitude!))
        : _locationService.geocodeByName(location.displayName);

    final roomsFuture = _searchRoomsWithRetry(
      city: location.city,
      neighborhood: location.neighborhood,
      type: state.selectedType,
    );

    try {
      // Les deux opérations démarrent en parallèle, mais sont attendues avec
      // leur type propre. Future.wait sur des types hétérogènes produit une
      // List<dynamic> en release et rendait le cast des chambres invalide.
      final coords = await coordsFuture;
      final rooms = await roomsFuture;
      if (requestId != _roomsRequestId) return;
      final establishments = _applyFilters(rooms, clearRadius: true);

      state = state.copyWith(
        allRooms: rooms,
        establishments: establishments,
        isLoadingRooms: false,
        mapCenter: coords,
      );
    } catch (error, stackTrace) {
      if (requestId != _roomsRequestId) return;
      _logSearchError('selectLocation', error, stackTrace);
      state = state.copyWith(
        isLoadingRooms: false,
        error: _searchErrorMessage(error),
      );
    }
  }

  // ── Ma position ───────────────────────────────

  Future<void> searchNearMe(LatLng position) async {
    final requestId = ++_roomsRequestId;
    state = state.copyWith(
      isLoadingRooms: true,
      clearError: true,
      clearEstablishment: true,
      mapCenter: position,
      userPosition: position,
    );

    try {
      final result = await _locationService.reverseGeocode(position);
      if (requestId != _roomsRequestId) return;
      if (result == null) {
        state = state.copyWith(
          isLoadingRooms: false,
          error: 'Impossible de détecter votre zone.',
        );
        return;
      }

      final rooms = await _searchRoomsWithRetry(
        city: result.city,
        neighborhood: result.neighborhood,
        type: state.selectedType,
      );
      if (requestId != _roomsRequestId) return;
      final establishments = _applyFilters(
        rooms,
        radiusCenter: position,
        radiusKm: state.radiusKm,
      );
      state = state.copyWith(
        allRooms: rooms,
        establishments: establishments,
        isLoadingRooms: false,
        radiusCenter: position,
      );
    } catch (error, stackTrace) {
      if (requestId != _roomsRequestId) return;
      _logSearchError('searchNearMe', error, stackTrace);
      state = state.copyWith(
        isLoadingRooms: false,
        error: _searchErrorMessage(error),
      );
    }
  }

  Future<void> searchWithCriteria({
    Location? location,
    LatLng? nearMePosition,
    LatLng? userPosition,
    String? type,
    PricingFilter? pricingFilter,
    double? maxBudget,
    double? radiusKm,
    int? minimumRoomCount,
  }) async {
    _suggestionsRequestId++;
    final requestId = ++_roomsRequestId;
    assert(location != null || nearMePosition != null);
    final minBudget = maxBudget == null ? null : maxBudget * 0.7;

    state = SearchState(
      suggestions: const [],
      allRooms: state.allRooms,
      establishments: state.establishments,
      isLoadingRooms: true,
      selectedType: type,
      selectedLocation: location,
      mapCenter: location?.hasCoordinates == true
          ? LatLng(location!.latitude!, location.longitude!)
          : nearMePosition,
      userPosition: userPosition ?? nearMePosition,
      pricingFilter: pricingFilter,
      minBudget: minBudget,
      maxBudget: maxBudget,
      radiusCenter: nearMePosition,
      radiusKm: nearMePosition == null ? null : radiusKm,
      minimumRoomCount: minimumRoomCount,
    );

    try {
      final LatLng? center;
      final String city;
      final String neighborhood;

      if (nearMePosition != null) {
        final area = await _locationService.reverseGeocode(nearMePosition);
        if (requestId != _roomsRequestId) return;
        if (area == null) {
          state = state.copyWith(
            isLoadingRooms: false,
            error: 'Impossible de détecter votre zone.',
          );
          return;
        }
        center = nearMePosition;
        city = area.city;
        neighborhood = area.neighborhood;
      } else {
        center = location!.hasCoordinates
            ? LatLng(location.latitude!, location.longitude!)
            : await _locationService.geocodeByName(location.displayName);
        if (requestId != _roomsRequestId) return;
        city = location.city;
        neighborhood = location.neighborhood;
      }

      final rooms = await _searchRoomsWithRetry(
        city: city,
        neighborhood: neighborhood,
        type: type,
      );
      if (requestId != _roomsRequestId) return;
      var appliedRadius = nearMePosition == null ? null : radiusKm;
      var establishments = _applyFilters(
        rooms,
        pricingFilter: pricingFilter,
        minBudget: minBudget,
        maxBudget: maxBudget,
        radiusCenter: nearMePosition,
        radiusKm: appliedRadius,
        clearRadius: nearMePosition == null,
        minimumRoomCount: minimumRoomCount,
      );

      if (nearMePosition != null && establishments.length < 3) {
        for (final expandedRadius in const [10.0, 15.0, 20.0]) {
          if (expandedRadius <= (appliedRadius ?? 0)) continue;
          appliedRadius = expandedRadius;
          establishments = _applyFilters(
            rooms,
            pricingFilter: pricingFilter,
            minBudget: minBudget,
            maxBudget: maxBudget,
            radiusCenter: nearMePosition,
            radiusKm: expandedRadius,
            minimumRoomCount: minimumRoomCount,
          );
          if (establishments.length >= 3) break;
        }
      }

      if (nearMePosition != null && establishments.isEmpty) {
        establishments = _applyFilters(
          rooms,
          pricingFilter: pricingFilter,
          minBudget: minBudget,
          maxBudget: maxBudget,
          clearRadius: true,
          minimumRoomCount: minimumRoomCount,
        );
        appliedRadius = null;
      }

      state = SearchState(
        suggestions: const [],
        allRooms: rooms,
        establishments: establishments,
        isLoadingRooms: false,
        selectedType: type,
        selectedLocation: location,
        mapCenter: center,
        userPosition: userPosition ?? nearMePosition,
        pricingFilter: pricingFilter,
        minBudget: minBudget,
        maxBudget: maxBudget,
        radiusCenter: nearMePosition,
        radiusKm: appliedRadius,
        minimumRoomCount: minimumRoomCount,
      );
    } catch (error, stackTrace) {
      if (requestId != _roomsRequestId) return;
      _logSearchError('searchWithCriteria', error, stackTrace);
      state = state.copyWith(
        isLoadingRooms: false,
        error: _searchErrorMessage(error),
      );
    }
  }

  // ── Sélection d'un établissement ─────────────

  void selectEstablishment(MapEstablishment establishment) {
    state = state.copyWith(selectedEstablishment: establishment);
  }

  void clearEstablishment() {
    state = state.copyWith(clearEstablishment: true);
  }

  // ── Filtre type établissement ─────────────────

  Future<void> filterByType(String? type) async {
    final requestId = ++_roomsRequestId;
    final newType = type == state.selectedType ? null : type;
    state = state.copyWith(
      selectedType: newType,
      clearType: newType == null,
      isLoadingRooms: true,
      clearError: true,
    );
    if (state.selectedLocation == null) {
      final nearMePosition = state.radiusCenter;
      if (nearMePosition != null) {
        await searchNearMe(nearMePosition);
        return;
      }
      state = state.copyWith(isLoadingRooms: false);
      return;
    }
    try {
      final rooms = await _searchRoomsWithRetry(
        city: state.selectedLocation!.city,
        neighborhood: state.selectedLocation!.neighborhood,
        type: newType,
      );
      if (requestId != _roomsRequestId) return;
      final establishments = _applyFilters(rooms);
      state = state.copyWith(
        allRooms: rooms,
        establishments: establishments,
        isLoadingRooms: false,
        clearError: true,
      );
    } catch (error, stackTrace) {
      if (requestId != _roomsRequestId) return;
      _logSearchError('filterByType', error, stackTrace);
      state = state.copyWith(
        isLoadingRooms: false,
        error: _searchErrorMessage(error),
      );
    }
  }

  // ── Filtre pricingType — local, sans appel réseau ──

  void setPricingFilter(PricingFilter? filter) {
    // Toggle : re-cliquer sur le filtre actif le désactive
    final newFilter = filter == state.pricingFilter ? null : filter;
    final establishments = _applyFilters(
      state.allRooms,
      pricingFilter: newFilter,
      clearPricingFilter: newFilter == null,
      minBudget: state.minBudget,
      maxBudget: state.maxBudget,
    );
    state = state.copyWith(
      pricingFilter: newFilter,
      clearPricingFilter: newFilter == null,
      establishments: establishments,
      clearEstablishment: true,
    );
  }

  // ── Filtre budget — local, sans appel réseau ──

  void setBudgetRange(double? min, double? max) {
    final establishments = _applyFilters(
      state.allRooms,
      pricingFilter: state.pricingFilter,
      minBudget: min,
      maxBudget: max,
    );
    // On reconstruit l'état directement pour éviter que copyWith
    // garde l'ancienne valeur quand min ou max est explicitement null.
    state = SearchState(
      suggestions: state.suggestions,
      allRooms: state.allRooms,
      establishments: establishments,
      isLoadingSuggestions: state.isLoadingSuggestions,
      isLoadingRooms: state.isLoadingRooms,
      selectedType: state.selectedType,
      selectedLocation: state.selectedLocation,
      selectedEstablishment: null,
      mapCenter: state.mapCenter,
      userPosition: state.userPosition,
      error: state.error,
      pricingFilter: state.pricingFilter,
      minBudget: min,
      maxBudget: max,
      radiusCenter: state.radiusCenter,
      radiusKm: state.radiusKm,
      minimumRoomCount: state.minimumRoomCount,
    );
  }

  void setRadiusFilter(LatLng center, double? radiusKm) {
    final establishments = _applyFilters(
      state.allRooms,
      pricingFilter: state.pricingFilter,
      minBudget: state.minBudget,
      maxBudget: state.maxBudget,
      radiusCenter: center,
      radiusKm: radiusKm,
      clearRadius: radiusKm == null,
    );

    state = state.copyWith(
      establishments: establishments,
      radiusCenter: radiusKm == null ? null : center,
      radiusKm: radiusKm,
      clearRadius: radiusKm == null,
      clearEstablishment: true,
    );
  }

  void clearSuggestions() {
    state = state.copyWith(clearSuggestions: true);
  }

  Future<List<HomeRoom>> _searchRoomsWithRetry({
    required String city,
    required String neighborhood,
    String? type,
  }) async {
    try {
      return await _repository.searchRooms(
        city: city,
        neighborhood: neighborhood,
        type: type,
      );
    } catch (error) {
      if (!_isRetryableSearchError(error)) rethrow;
      await Future<void>.delayed(const Duration(milliseconds: 450));
      return _repository.searchRooms(
        city: city,
        neighborhood: neighborhood,
        type: type,
      );
    }
  }

  bool _isRetryableSearchError(Object error) {
    if (error is! DioException) return false;
    return error.type == DioExceptionType.connectionError ||
        error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.receiveTimeout ||
        error.type == DioExceptionType.sendTimeout ||
        (error.response?.statusCode ?? 0) >= 500;
  }

  String _searchErrorMessage(Object error) {
    if (error is DioException) {
      if (error.type == DioExceptionType.connectionError) {
        return 'Connexion indisponible. Vérifie Internet puis réessaie.';
      }
      if (error.type == DioExceptionType.connectionTimeout ||
          error.type == DioExceptionType.receiveTimeout ||
          error.type == DioExceptionType.sendTimeout) {
        return 'La recherche prend trop de temps. Réessaie dans un instant.';
      }
      final status = error.response?.statusCode;
      if (status != null && status >= 500) {
        return 'Le service de recherche est momentanément indisponible.';
      }
      if (status != null && status >= 400) {
        return 'Certains critères de recherche ne sont pas acceptés.';
      }
    }
    if (error is FormatException || error is TypeError) {
      return 'Certaines données reçues sont invalides. Réessaie.';
    }
    return 'La recherche n’a pas pu être terminée. Réessaie.';
  }

  void _logSearchError(
    String operation,
    Object error,
    StackTrace stackTrace,
  ) {
    debugPrint('[Search][$operation] $error');
    debugPrintStack(stackTrace: stackTrace);
  }

  // ── Helpers ───────────────────────────────────

  /// Applique pricingFilter + budget sur une liste de chambres
  /// et groupe par établissement.
  List<MapEstablishment> _applyFilters(
    List<HomeRoom> rooms, {
    PricingFilter? pricingFilter,
    bool clearPricingFilter = false,
    double? minBudget,
    double? maxBudget,
    LatLng? radiusCenter,
    double? radiusKm,
    bool clearRadius = false,
    int? minimumRoomCount,
  }) {
    if (!clearPricingFilter) pricingFilter ??= state.pricingFilter;
    minBudget ??= state.minBudget;
    maxBudget ??= state.maxBudget;
    if (!clearRadius) {
      radiusCenter ??= state.radiusCenter;
      radiusKm ??= state.radiusKm;
    }

    var filtered = rooms
        .map((room) {
          if (pricingFilter == null) return room;
          final matchingPricing = room.pricingForTypes(pricingFilter.types);
          return matchingPricing == null
              ? null
              : room.withPricing(matchingPricing);
        })
        .whereType<HomeRoom>()
        .where((r) {
          // Filtre budget : au moins un des prix dans la plage
          final best = _bestPrice(r);
          if (minBudget != null && best < minBudget) return false;
          if (maxBudget != null && best > maxBudget) return false;
          return true;
        })
        .toList();

    final matchingPieces = minimumRoomCount == null
        ? filtered
        : filtered
            .where(
              (room) =>
                  room.establishmentType != 'RESIDENCE_MEUBLEE' ||
                  (room.numberOfPieces ?? 0) >= minimumRoomCount,
            )
            .toList(growable: false);
    final establishments = _buildEstablishments(matchingPieces);
    return _filterByRadius(establishments, radiusCenter, radiusKm);
  }

  List<MapEstablishment> _filterByRadius(
    List<MapEstablishment> establishments,
    LatLng? center,
    double? radiusKm,
  ) {
    if (center == null || radiusKm == null) return establishments;

    const distance = Distance();
    final maxMeters = radiusKm * 1000;
    return establishments.where((establishment) {
      if (!establishment.hasCoordinates) return false;
      final meters = distance.as(
        LengthUnit.Meter,
        center,
        LatLng(establishment.latitude!, establishment.longitude!),
      );
      return meters <= maxMeters;
    }).toList(growable: false);
  }

  /// Prix représentatif d'une chambre (min entre semaine et weekend)
  double _bestPrice(HomeRoom r) {
    final w = r.weekdayPrice ?? double.infinity;
    final e = r.weekendPrice ?? double.infinity;
    return w < e ? w : e;
  }

  /// Groupe les chambres filtrées par établissement
  List<MapEstablishment> _buildEstablishments(List<HomeRoom> rooms) {
    final grouped = <String, List<HomeRoom>>{};
    for (final room in rooms) {
      grouped.putIfAbsent(room.establishmentId, () => []).add(room);
    }

    final result = grouped.entries.map((entry) {
      final estRooms = entry.value;
      final first = estRooms.first;
      return MapEstablishment(
        id: first.establishmentId,
        name: first.establishmentName,
        type: first.establishmentType,
        totalRooms: first.establishmentTotalRooms,
        city: first.city,
        neighborhood: first.neighborhood,
        coverPhotoUrl: first.establishmentCoverPhotoUrl ?? first.coverPhotoUrl,
        latitude: first.establishmentLatitude,
        longitude: first.establishmentLongitude,
        rooms: estRooms,
      );
    }).toList();

    debugPrint(
        '[Search] ${rooms.length} chambre(s) filtrée(s) → ${result.length} établissement(s)');

    return result;
  }
}
