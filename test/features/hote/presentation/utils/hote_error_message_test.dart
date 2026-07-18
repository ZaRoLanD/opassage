import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opassage/features/hote/presentation/utils/hote_error_message.dart';

void main() {
  test('affiche le message metier retourne par le backend', () {
    final error = DioException(
      requestOptions: RequestOptions(path: '/establishments'),
      response: Response<dynamic>(
        requestOptions: RequestOptions(path: '/establishments'),
        statusCode: 409,
        data: {
          'success': false,
          'message': 'Vous possedez deja un etablissement portant ce nom',
        },
      ),
    );

    expect(
      hoteFriendlyError(error),
      'Vous possedez deja un etablissement portant ce nom',
    );
  });

  test('affiche le detail d une erreur de validation', () {
    final error = DioException(
      requestOptions: RequestOptions(path: '/establishments'),
      response: Response<dynamic>(
        requestOptions: RequestOptions(path: '/establishments'),
        statusCode: 400,
        data: {
          'message': 'Erreurs de validation',
          'data': {'city': 'La ville est obligatoire'},
        },
      ),
    );

    expect(hoteFriendlyError(error), 'La ville est obligatoire');
  });

  test('distingue un delai serveur d une absence de connexion', () {
    final timeout = DioException(
      requestOptions: RequestOptions(path: '/establishments'),
      type: DioExceptionType.receiveTimeout,
    );
    final offline = DioException(
      requestOptions: RequestOptions(path: '/establishments'),
      type: DioExceptionType.connectionError,
    );

    expect(hoteFriendlyError(timeout), contains('trop de temps'));
    expect(hoteFriendlyError(offline), contains('Verifie internet'));
  });
}
