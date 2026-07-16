import 'package:firebase_auth/firebase_auth.dart';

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
    await _firebaseAuth.verifyPhoneNumber(
      phoneNumber: _normalizePhoneNumber(phoneNumber),
      verificationCompleted: (credential) async {
        final userCredential = await _firebaseAuth.signInWithCredential(
          credential,
        );
        final token = await userCredential.user?.getIdToken(true);
        if (token != null && token.isNotEmpty) {
          onAutoVerified?.call(token);
        }
      },
      verificationFailed: (exception) {
        onError(exception.message ?? 'Verification SMS impossible');
      },
      codeSent: (verificationId, _) {
        onCodeSent(verificationId);
      },
      codeAutoRetrievalTimeout: (_) {},
    );
  }

  Future<String> verifyCode({
    required String verificationId,
    required String smsCode,
  }) async {
    final credential = PhoneAuthProvider.credential(
      verificationId: verificationId,
      smsCode: smsCode,
    );
    final userCredential = await _firebaseAuth.signInWithCredential(
      credential,
    );
    final token = await userCredential.user?.getIdToken(true);
    if (token == null || token.isEmpty) {
      throw Exception('Token Firebase indisponible');
    }
    return token;
  }

  String _normalizePhoneNumber(String phoneNumber) {
    final trimmed = phoneNumber.trim();
    if (trimmed.startsWith('+')) return trimmed.replaceAll(' ', '');
    final digits = trimmed.replaceAll(RegExp(r'\D'), '');
    if (digits.startsWith('00')) return '+${digits.substring(2)}';
    if (digits.startsWith('0') && digits.length == 10) {
      return '+225${digits.substring(1)}';
    }
    return '+$digits';
  }
}
