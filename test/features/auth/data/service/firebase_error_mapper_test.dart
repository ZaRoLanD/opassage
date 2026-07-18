import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opassage/features/auth/data/service/firebase_error_mapper.dart';

void main() {
  test('traduit une erreur Firebase de code SMS invalide', () {
    final error = FirebaseAuthException(
      code: 'invalid-verification-code',
    );

    expect(firebaseErrorMessage(error), 'Le code SMS saisi est incorrect.');
  });

  test('masque le code technique Google API 10', () {
    final error = PlatformException(
      code: 'sign_in_failed',
      message: 'com.google.android.gms.common.api.ApiException: 10',
    );

    final message = firebaseErrorMessage(error);
    expect(message, contains('Connexion Google indisponible'));
    expect(message, isNot(contains('ApiException')));
    expect(message, isNot(contains('10')));
  });

  test('identifie une erreur reseau Firebase', () {
    final error = FirebaseAuthException(code: 'network-request-failed');

    expect(firebaseErrorMessage(error), contains('connexion internet'));
  });

  test('explique lorsque Firebase Phone Auth est desactive', () {
    final error = FirebaseAuthException(code: 'operation-not-allowed');

    expect(
      firebaseErrorMessage(error),
      'L’envoi de SMS Firebase n’est pas activé pour cette application.',
    );
  });
}
