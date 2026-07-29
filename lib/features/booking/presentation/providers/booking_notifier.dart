import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:opassage/core/api/api_exception.dart';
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
      state = state.copyWith(
        status: BookingStatus.error,
        error: bookingErrorMessage(e),
      );
    }
  }

  void reset() => state = const BookingState();
}

final bookingNotifierProvider =
    StateNotifierProvider.autoDispose<BookingNotifier, BookingState>((ref) {
  return BookingNotifier(ref.watch(reservationRepositoryProvider));
});

String bookingErrorMessage(Object error) {
  final apiError = switch (error) {
    ApiException exception => exception,
    DioException(error: final ApiException exception) => exception,
    _ => null,
  };
  if (apiError != null && apiError.message.trim().isNotEmpty) {
    return apiError.message.trim();
  }

  if (error is DioException) {
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return 'Le serveur met trop de temps a repondre. Reessaie dans un instant.';
      case DioExceptionType.connectionError:
        return 'Impossible de joindre O’Passage. Verifie la connexion internet du telephone.';
      case DioExceptionType.badCertificate:
        return 'La connexion securisee au serveur a echoue.';
      case DioExceptionType.cancel:
        return 'La demande de reservation a ete annulee.';
      case DioExceptionType.badResponse:
      case DioExceptionType.unknown:
        break;
    }
  }

  final message = error.toString().replaceFirst('Exception: ', '').trim();
  if (message.contains('date d’arrivée') ||
      message.contains("date d'arrivee") ||
      message.contains('déjà passée') ||
      message.contains('deja passee')) {
    return 'Cette heure d’arrivee est deja passee. Choisis une date et une heure a venir.';
  }
  return 'Reservation impossible pour le moment. Reessaie dans un instant.';
}
