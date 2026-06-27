import 'package:opassage/features/home/domain/models/home_room.dart';

class HomeState {
  final List<HomeRoom> rooms;
  final bool isLoading;
  final String? error;
  final String? selectedType;

  const HomeState({
    this.rooms = const [],
    this.isLoading = false,
    this.error,
    this.selectedType,
  });

  HomeState copyWith({
    List<HomeRoom>? rooms,
    bool? isLoading,
    String? error,
    String? selectedType,
    bool clearError = false,
    bool clearType = false,
  }) {
    return HomeState(
      rooms: rooms ?? this.rooms,
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : error ?? this.error,
      selectedType:
          clearType ? null : selectedType ?? this.selectedType,
    );
  }
}