import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:opassage/core/api/dio_provider.dart';
import 'package:opassage/features/booking/data/datasource/reservation_remote_datasource.dart';
import 'package:opassage/features/booking/data/repository/reservation_repository.dart';
import 'package:opassage/features/booking/domain/models/reservation.dart';

// ── Providers ────────────────────────────────────

final reservationDatasourceProvider =
    Provider<ReservationRemoteDatasource>((ref) {
  return ReservationRemoteDatasource(ref.watch(dioProvider));
});

final reservationRepositoryProvider = Provider<ReservationRepository>((ref) {
  return ReservationRepository(ref.watch(reservationDatasourceProvider));
});

// ── État ──────────────────────────────────────────

enum BookingStatus { idle, loading, success, error }

class BookingState {
  final BookingStatus status;
  final Reservation? reservation;
  final String? error;

  const BookingState({
    this.status = BookingStatus.idle,
    this.reservation,
    this.error,
  });

  BookingState copyWith({
    BookingStatus? status,
    Reservation? reservation,
    String? error,
  }) {
    return BookingState(
      status: status ?? this.status,
      reservation: reservation ?? this.reservation,
      error: error,
    );
  }
}

// ── Notifier ──────────────────────────────────────

class BookingNotifier extends StateNotifier<BookingState> {
  final ReservationRepository _repository;

  BookingNotifier(this._repository) : super(const BookingState());

  Future<void> confirm({
    required String roomId,
    required String roomPricingId,
    required DateTime checkInAt,
    required int guestCount,
    String? specialRequests,
  }) async {
    state = state.copyWith(status: BookingStatus.loading, error: null);
    try {
      final reservation = await _repository.createReservation(
        roomId: roomId,
        roomPricingId: roomPricingId,
        checkInAt: checkInAt,
        guestCount: guestCount,
        specialRequests: specialRequests,
      );
      state = state.copyWith(
          status: BookingStatus.success, reservation: reservation);
    } catch (e) {
      String message = e.toString();
      if (message.contains('Exception:')) {
        message = message.replaceFirst('Exception: ', '');
      }
      state = state.copyWith(status: BookingStatus.error, error: message);
    }
  }

  void reset() => state = const BookingState();
}

final bookingNotifierProvider =
    StateNotifierProvider.autoDispose<BookingNotifier, BookingState>((ref) {
  return BookingNotifier(ref.watch(reservationRepositoryProvider));
});
