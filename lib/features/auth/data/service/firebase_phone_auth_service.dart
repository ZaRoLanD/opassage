import 'package:firebase_auth/firebase_auth.dart';
import 'package:opassage/features/auth/data/service/firebase_error_mapper.dart';

class FirebasePhoneAuthService {
  final FirebaseAuth _firebaseAuth;
  int? _resendToken;
  String? _lastPhoneNumber;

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
      final normalizedPhone = _normalizePhoneNumber(phoneNumber);
      if (_lastPhoneNumber != normalizedPhone) {
        _resendToken = null;
        _lastPhoneNumber = normalizedPhone;
      }
      await _firebaseAuth.verifyPhoneNumber(
        phoneNumber: normalizedPhone,
        forceResendingToken: _resendToken,
        verificationCompleted: (credential) async {
          try {
            final user = await _linkPhoneCredential(credential);
            final token = await user.getIdToken(true);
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
        codeSent: (verificationId, resendToken) {
          _resendToken = resendToken;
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
      final user = await _linkPhoneCredential(credential);
      final token = await user.getIdToken(true);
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

  Future<User> _linkPhoneCredential(PhoneAuthCredential credential) async {
    var user = _firebaseAuth.currentUser;
    if (user == null) {
      throw Exception(
        'La session du compte est introuvable. Reessaie la connexion.',
      );
    }

    if (user.providerData.any((provider) => provider.providerId == 'phone')) {
      await user.updatePhoneNumber(credential);
      await user.reload();
      return _firebaseAuth.currentUser ?? user;
    }
    final linked = await user.linkWithCredential(credential);
    final linkedUser = linked.user;
    if (linkedUser == null) {
      throw Exception('La verification SMS n\'a pas pu etre finalisee.');
    }
    return linkedUser;
  }
}
