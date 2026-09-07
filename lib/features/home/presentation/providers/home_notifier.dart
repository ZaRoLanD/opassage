import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:opassage/core/api/dio_provider.dart';
import 'package:opassage/features/home/data/datasource/home_remote_datasource.dart';
import 'package:opassage/features/home/data/repository/home_repository.dart';
import 'package:opassage/features/home/presentation/providers/home_state.dart';

export 'home_state.dart';

// Providers

final homeDatasourceProvider = Provider<HomeRemoteDatasource>((ref) {
  return HomeRemoteDatasource(ref.watch(dioProvider));
});

final homeRepositoryProvider = Provider<HomeRepository>((ref) {
  return HomeRepository(ref.watch(homeDatasourceProvider));
});

final homeNotifierProvider =
    StateNotifierProvider<HomeNotifier, HomeState>((ref) {
  return HomeNotifier(ref.watch(homeRepositoryProvider));
});

// Notifier

class HomeNotifier extends StateNotifier<HomeState> {
  final HomeRepository _repository;
  int _roomsRequestId = 0;
  int _promotionsRequestId = 0;

  HomeNotifier(this._repository) : super(const HomeState()) {
    loadRooms();
    loadPromotions();
  }

  Future<void> loadRooms({String? type}) async {
    final requestId = ++_roomsRequestId;
    state = state.copyWith(
      isLoading: true,
      clearError: true,
      selectedType: type,
    );

    try {
      final rooms = await _repository.getPromotedRooms(type: type, limit: 20);
      if (requestId != _roomsRequestId) return;
      state = state.copyWith(rooms: rooms, isLoading: false);
    } catch (_) {
      if (requestId != _roomsRequestId) return;
      state = state.copyWith(
        isLoading: false,
        error: 'Impossible de charger les chambres.',
      );
    }
  }

  void filterByType(String? type) {
    if (type == state.selectedType) {
      loadRooms();
    } else {
      loadRooms(type: type);
    }
  }

  Future<void> loadPromotions() async {
    final requestId = ++_promotionsRequestId;
    state = state.copyWith(isLoadingPromotions: true);

    try {
      final promotions = await _repository.getActivePromotions();
      if (requestId != _promotionsRequestId) return;
      state = state.copyWith(
        promotions: promotions,
        isLoadingPromotions: false,
      );
    } catch (_) {
      if (requestId != _promotionsRequestId) return;
      state = state.copyWith(isLoadingPromotions: false);
    }
  }
}
