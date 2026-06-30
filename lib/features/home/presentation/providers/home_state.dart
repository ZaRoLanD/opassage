import 'package:opassage/features/home/domain/models/home_room.dart';
import 'package:opassage/features/home/domain/models/home_promotion.dart';

class HomeState {
  final List<HomeRoom> rooms;
  final List<HomePromotion> promotions;
  final bool isLoading;
  final bool isLoadingPromotions;
  final String? error;
  final String? selectedType;

  const HomeState({
    this.rooms = const [],
    this.promotions = const [],
    this.isLoading = false,
    this.isLoadingPromotions = false,
    this.error,
    this.selectedType,
  });

  HomeState copyWith({
    List<HomeRoom>? rooms,
    List<HomePromotion>? promotions,
    bool? isLoading,
    bool? isLoadingPromotions,
    String? error,
    String? selectedType,
    bool clearError = false,
    bool clearType = false,
  }) {
    return HomeState(
      rooms: rooms ?? this.rooms,
      promotions: promotions ?? this.promotions,
      isLoading: isLoading ?? this.isLoading,
      isLoadingPromotions: isLoadingPromotions ?? this.isLoadingPromotions,
      error: clearError ? null : error ?? this.error,
      selectedType: clearType ? null : selectedType ?? this.selectedType,
    );
  }
}
