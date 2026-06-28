import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:opassage/core/api/dio_provider.dart';
import 'package:opassage/core/utils/location_service.dart';
import 'package:opassage/features/home/data/datasource/home_remote_datasource.dart';
import 'package:opassage/features/home/domain/models/home_room.dart';
import 'package:opassage/features/search/data/datasource/search_remote_datasource.dart';
import 'package:opassage/features/search/data/repository/search_repository.dart';
import 'package:opassage/features/search/domain/models/location.dart';
import 'package:opassage/features/search/domain/models/map_establishment.dart';

// ── State ────────────────────────────────────────

class SearchState {
  final List<Location> suggestions;
  final List<HomeRoom> rooms;
  final List<MapEstablishment> establishments;
  final bool isLoadingSuggestions;
  final bool isLoadingRooms;
  final String? selectedType;
  final Location? selectedLocation;
  final MapEstablishment? selectedEstablishment;
  final LatLng? mapCenter;
  final String? error;

  const SearchState({
    this.suggestions = const [],
    this.rooms = const [],
    this.establishments = const [],
    this.isLoadingSuggestions = false,
    this.isLoadingRooms = false,
    this.selectedType,
    this.selectedLocation,
    this.selectedEstablishment,
    this.mapCenter,
    this.error,
  });

  SearchState copyWith({
    List<Location>? suggestions,
    List<HomeRoom>? rooms,
    List<MapEstablishment>? establishments,
    bool? isLoadingSuggestions,
    bool? isLoadingRooms,
    String? selectedType,
    Location? selectedLocation,
    MapEstablishment? selectedEstablishment,
    LatLng? mapCenter,
    String? error,
    bool clearSuggestions = false,
    bool clearError = false,
    bool clearLocation = false,
    bool clearEstablishment = false,
  }) {
    return SearchState(
      suggestions: clearSuggestions ? [] : suggestions ?? this.suggestions,
      rooms: rooms ?? this.rooms,
      establishments: establishments ?? this.establishments,
      isLoadingSuggestions: isLoadingSuggestions ?? this.isLoadingSuggestions,
      isLoadingRooms: isLoadingRooms ?? this.isLoadingRooms,
      selectedType: selectedType ?? this.selectedType,
      selectedLocation:
          clearLocation ? null : selectedLocation ?? this.selectedLocation,
      selectedEstablishment: clearEstablishment
          ? null
          : selectedEstablishment ?? this.selectedEstablishment,
      mapCenter: mapCenter ?? this.mapCenter,
      error: clearError ? null : error ?? this.error,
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

  SearchNotifier(this._repository, this._locationService)
      : super(const SearchState());

  // ── Autocomplétion ────────────────────────────

  Future<void> searchLocations(String query) async {
    if (query.trim().length < 2) {
      state = state.copyWith(clearSuggestions: true);
      return;
    }
    state = state.copyWith(isLoadingSuggestions: true);
    try {
      final suggestions = await _repository.searchLocations(query);
      state = state.copyWith(
        suggestions: suggestions,
        isLoadingSuggestions: false,
      );
    } catch (_) {
      state = state.copyWith(
        isLoadingSuggestions: false,
        clearSuggestions: true,
      );
    }
  }

  // ── Sélection d'une localisation ─────────────

  Future<void> selectLocation(Location location) async {
    state = state.copyWith(
      selectedLocation: location,
      clearSuggestions: true,
      clearEstablishment: true,
      isLoadingRooms: true,
      clearError: true,
    );

    // Coordonnées centre + chargement des chambres en parallèle
    final coordsFuture = location.hasCoordinates
        ? Future.value(LatLng(location.latitude!, location.longitude!))
        : _locationService.geocodeByName(location.displayName);

    final roomsFuture = _repository.searchRooms(
      city: location.city,
      neighborhood: location.neighborhood,
      type: state.selectedType,
    );

    final results = await Future.wait([coordsFuture, roomsFuture]);
    final coords = results[0] as LatLng?;
    final rooms = results[1] as List<HomeRoom>;

    final establishments = _buildEstablishments(rooms);

    state = state.copyWith(
      rooms: rooms,
      establishments: establishments,
      isLoadingRooms: false,
      mapCenter: coords,
    );
  }

  // ── Ma position ───────────────────────────────

  /// Recentre la carte sur le GPS et recharge les établissements autour.
  Future<void> searchNearMe(LatLng position) async {
    state = state.copyWith(
      isLoadingRooms: true,
      clearError: true,
      clearEstablishment: true,
      mapCenter: position,
    );

    final result = await _locationService.reverseGeocode(position);
    if (result == null) {
      state = state.copyWith(
        isLoadingRooms: false,
        error: 'Impossible de détecter votre zone.',
      );
      return;
    }

    try {
      final rooms = await _repository.searchRooms(
        city: result.city,
        neighborhood: result.neighborhood,
        type: state.selectedType,
      );
      final establishments = _buildEstablishments(rooms);
      state = state.copyWith(
        rooms: rooms,
        establishments: establishments,
        isLoadingRooms: false,
      );
    } catch (_) {
      state = state.copyWith(
        isLoadingRooms: false,
        error: 'Impossible de charger les établissements.',
      );
    }
  }

  // ── Sélection d'un établissement (tap marqueur) ──

  void selectEstablishment(MapEstablishment establishment) {
    state = state.copyWith(selectedEstablishment: establishment);
  }

  void clearEstablishment() {
    state = state.copyWith(clearEstablishment: true);
  }

  // ── Filtre par type ───────────────────────────

  Future<void> filterByType(String? type) async {
    final newType = type == state.selectedType ? null : type;
    state = state.copyWith(selectedType: newType, isLoadingRooms: true);
    if (state.selectedLocation == null) return;
    try {
      final rooms = await _repository.searchRooms(
        city: state.selectedLocation!.city,
        neighborhood: state.selectedLocation!.neighborhood,
        type: newType,
      );
      final establishments = _buildEstablishments(rooms);
      state = state.copyWith(
        rooms: rooms,
        establishments: establishments,
        isLoadingRooms: false,
      );
    } catch (_) {
      state = state.copyWith(
        isLoadingRooms: false,
        error: 'Impossible de charger les établissements.',
      );
    }
  }

  void clearSuggestions() {
    state = state.copyWith(clearSuggestions: true);
  }

  // ── Helpers ───────────────────────────────────

  /// Groupe les chambres par établissement.
  /// Les coordonnées viennent directement du DTO (pas de géocodage).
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
        city: first.city,
        neighborhood: first.neighborhood,
        coverPhotoUrl: first.coverPhotoUrl,
        latitude: first.establishmentLatitude,
        longitude: first.establishmentLongitude,
        rooms: estRooms,
      );
    }).toList();

    // Debug — à retirer en production
    debugPrint('[Search] ${rooms.length} chambre(s) → ${result.length} établissement(s)');
    for (final e in result) {
      debugPrint('[Search] "${e.name}" lat=${e.latitude} lng=${e.longitude} hasCoords=${e.hasCoordinates}');
    }

    return result;
  }
}
