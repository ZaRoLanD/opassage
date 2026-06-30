import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:opassage/core/api/dio_provider.dart';
import 'package:opassage/features/home/data/datasource/home_remote_datasource.dart';
import 'package:opassage/features/home/data/repository/home_repository.dart';
import 'package:opassage/features/home/presentation/providers/home_state.dart';

export 'home_state.dart';

// ── Providers ────────────────────────────────────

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

// ── Notifier ─────────────────────────────────────

class HomeNotifier extends StateNotifier<HomeState> {
  final HomeRepository _repository;

  HomeNotifier(this._repository) : super(const HomeState()) {
    loadRooms();
    loadPromotions();
  }

  Future<void> loadRooms({String? type}) async {
    state = state.copyWith(
      isLoading: true,
      clearError: true,
      selectedType: type,
    );

    try {
      final rooms = await _repository.getPopularRooms(type: type);
      state = state.copyWith(rooms: rooms, isLoading: false);
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        error: 'Impossible de charger les chambres.',
      );
    }
  }

  void filterByType(String? type) {
    if (type == state.selectedType) {
      loadRooms(); // Désélectionner → tout charger
    } else {
      loadRooms(type: type);
    }
  }

  Future<void> loadPromotions() async {
    state = state.copyWith(isLoadingPromotions: true);

    try {
      final promotions = await _repository.getActivePromotions();
      state = state.copyWith(
        promotions: promotions,
        isLoadingPromotions: false,
      );
    } catch (_) {
      state = state.copyWith(isLoadingPromotions: false);
    }
  }
}
