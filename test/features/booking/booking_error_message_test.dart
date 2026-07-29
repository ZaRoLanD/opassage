import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opassage/core/api/api_exception.dart';
import 'package:opassage/features/booking/presentation/providers/booking_notifier.dart';

void main() {
  test('affiche directement le message metier du backend', () {
    final error = DioException(
      requestOptions: RequestOptions(path: '/reservations'),
      type: DioExceptionType.badResponse,
      error: const ApiException(
        statusCode: 400,
        message: "La date d'arrivee est deja passee.",
      ),
    );

    expect(
      bookingErrorMessage(error),
      "La date d'arrivee est deja passee.",
    );
  });

  test('distingue une absence de connexion', () {
    final error = DioException(
      requestOptions: RequestOptions(path: '/reservations'),
      type: DioExceptionType.connectionError,
    );

    expect(
      bookingErrorMessage(error),
      contains('connexion internet'),
    );
  });
}
