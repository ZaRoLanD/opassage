import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_facebook_auth/flutter_facebook_auth.dart';
import 'package:opassage/features/auth/data/service/firebase_error_mapper.dart';

class FacebookAuthService {
  final FirebaseAuth _firebaseAuth;
  final FacebookAuth _facebookAuth;

  FacebookAuthService({
    FirebaseAuth? firebaseAuth,
    FacebookAuth? facebookAuth,
  })  : _firebaseAuth = firebaseAuth ?? FirebaseAuth.instance,
        _facebookAuth = facebookAuth ?? FacebookAuth.instance;

  Future<String?> signInAndGetFirebaseIdToken() async {
    try {
      final result = await _facebookAuth.login(
        permissions: const ['email', 'public_profile'],
        loginTracking: LoginTracking.enabled,
      );

      if (result.status == LoginStatus.cancelled) return null;
      if (result.status != LoginStatus.success || result.accessToken == null) {
        throw Exception(result.message ?? 'Connexion Facebook impossible');
      }

      final credential = FacebookAuthProvider.credential(
        result.accessToken!.tokenString,
      );
      final userCredential = await _firebaseAuth.signInWithCredential(
        credential,
      );

      return await userCredential.user?.getIdToken(true);
    } catch (error) {
      throw Exception(firebaseErrorMessage(error));
    }
  }

  Future<void> signOut() async {
    await _facebookAuth.logOut();
    await _firebaseAuth.signOut();
  }
}
