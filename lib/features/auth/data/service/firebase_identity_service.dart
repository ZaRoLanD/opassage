import 'package:firebase_auth/firebase_auth.dart';
import 'package:opassage/features/auth/data/service/firebase_error_mapper.dart';

class FirebaseIdentityService {
  final FirebaseAuth _firebaseAuth;

  FirebaseIdentityService({FirebaseAuth? firebaseAuth})
      : _firebaseAuth = firebaseAuth ?? FirebaseAuth.instance;

  Future<String?> currentIdToken(String expectedEmail) async {
    final user = _firebaseAuth.currentUser;
    if (user == null ||
        user.email?.toLowerCase() != expectedEmail.trim().toLowerCase()) {
      return null;
    }
    return user.getIdToken(true);
  }

  Future<void> openSession(String customToken) async {
    try {
      await _firebaseAuth.signInWithCustomToken(customToken);
    } on FirebaseAuthException catch (error) {
      throw Exception(firebaseErrorMessage(error));
    }
  }

  Future<void> sendEmailVerification(String expectedEmail) async {
    try {
      final user = await _reloadExpectedUser(expectedEmail);
      if (user.emailVerified) return;
      await user.sendEmailVerification();
    } on FirebaseAuthException catch (error) {
      throw Exception(firebaseErrorMessage(error));
    }
  }

  Future<void> sendPasswordResetEmail(String email) async {
    try {
      await _firebaseAuth.setLanguageCode('fr');
      await _firebaseAuth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (error) {
      if (error.code == 'user-not-found') return;
      throw Exception(firebaseErrorMessage(error));
    }
  }

  Future<String> signInAfterPasswordReset({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _firebaseAuth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final token = await credential.user?.getIdToken(true);
      if (token == null || token.isEmpty) {
        throw Exception('La connexion n\'a pas pu etre finalisee.');
      }
      return token;
    } on FirebaseAuthException catch (error) {
      throw Exception(firebaseErrorMessage(error));
    }
  }

  Future<String> verifiedEmailIdToken(String expectedEmail) async {
    try {
      final user = await _reloadExpectedUser(expectedEmail);
      if (!user.emailVerified) {
        throw Exception(
          'Ton email n\'est pas encore valide. Ouvre le lien recu, puis reessaie.',
        );
      }
      final token = await user.getIdToken(true);
      if (token == null || token.isEmpty) {
        throw Exception('La verification n\'a pas pu etre finalisee.');
      }
      return token;
    } on FirebaseAuthException catch (error) {
      throw Exception(firebaseErrorMessage(error));
    }
  }

  Future<User> _reloadExpectedUser(String expectedEmail) async {
    await _firebaseAuth.currentUser?.reload();
    final user = _firebaseAuth.currentUser;
    if (user == null) {
      throw Exception('Session introuvable. Reessaie dans un instant.');
    }
    if (user.email?.toLowerCase() != expectedEmail.trim().toLowerCase()) {
      throw Exception(
        'La session ne correspond pas a ton adresse email.',
      );
    }
    return user;
  }

  Future<void> signOut() => _firebaseAuth.signOut();
}
