import 'package:firebase_auth/firebase_auth.dart';
import 'package:opassage/features/auth/data/service/firebase_error_mapper.dart';

class FirebasePhoneAuthService {
  final FirebaseAuth _firebaseAuth;

  FirebasePhoneAuthService({
    FirebaseAuth? firebaseAuth,
  }) : _firebaseAuth = firebaseAuth ?? FirebaseAuth.instance;

  Future<void> sendCode({
    required String phoneNumber,
    required void Function(String verificationId) onCodeSent,
    required void Function(String message) onError,
    void Function(String firebaseIdToken)? onAutoVerified,
  }) async {
    try {
      await _firebaseAuth.verifyPhoneNumber(
        phoneNumber: _normalizePhoneNumber(phoneNumber),
        verificationCompleted: (credential) async {
          try {
            final userCredential = await _firebaseAuth.signInWithCredential(
              credential,
            );
            final token = await userCredential.user?.getIdToken(true);
            if (token != null && token.isNotEmpty) {
              onAutoVerified?.call(token);
            }
          } catch (error) {
            onError(firebaseErrorMessage(error));
          }
        },
        verificationFailed: (exception) {
          onError(firebaseErrorMessage(exception));
        },
        codeSent: (verificationId, _) {
          onCodeSent(verificationId);
        },
        codeAutoRetrievalTimeout: (_) {},
      );
    } catch (error) {
      throw Exception(firebaseErrorMessage(error));
    }
  }

  Future<String> verifyCode({
    required String verificationId,
    required String smsCode,
  }) async {
    try {
      final credential = PhoneAuthProvider.credential(
        verificationId: verificationId,
        smsCode: smsCode,
      );
      final userCredential = await _firebaseAuth.signInWithCredential(
        credential,
      );
      final token = await userCredential.user?.getIdToken(true);
      if (token == null || token.isEmpty) {
        throw Exception('La vérification SMS n’a pas pu être finalisée.');
      }
      return token;
    } on FirebaseAuthException catch (error) {
      throw Exception(firebaseErrorMessage(error));
    }
  }

  String _normalizePhoneNumber(String phoneNumber) {
    final normalized = phoneNumber.replaceAll(RegExp(r'[\s()-]'), '');
    if (!RegExp(r'^\+[1-9]\d{7,14}$').hasMatch(normalized)) {
      throw const FormatException(
        'Le numéro doit inclure un indicatif pays valide',
      );
    }
    return normalized;
  }
}
