import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/services.dart';

String firebaseErrorMessage(Object error) {
  if (error is FormatException) {
    return error.message;
  }
  if (error is FirebaseAuthException) {
    return _firebaseAuthCodeMessage(error.code);
  }
  if (error is PlatformException) {
    return _platformCodeMessage(error.code, error.message);
  }
  return 'Le service de connexion est temporairement indisponible.';
}

String _firebaseAuthCodeMessage(String code) {
  switch (code.toLowerCase()) {
    case 'network-request-failed':
      return 'Aucune connexion internet. Vérifie le réseau du téléphone.';
    case 'invalid-phone-number':
      return 'Ce numéro est invalide. Vérifie le pays et le numéro.';
    case 'invalid-email':
      return 'Cette adresse email est invalide.';
    case 'wrong-password':
    case 'invalid-login-credentials':
      return 'Email ou mot de passe incorrect.';
    case 'user-not-found':
      return 'Email ou mot de passe incorrect.';
    case 'invalid-verification-code':
      return 'Le code SMS saisi est incorrect.';
    case 'session-expired':
      return 'Le code SMS a expiré. Demande un nouveau code.';
    case 'too-many-requests':
      return 'Trop de tentatives. Patiente quelques minutes avant de réessayer.';
    case 'quota-exceeded':
      return 'Le service SMS est temporairement indisponible.';
    case 'user-disabled':
      return 'Ce compte a été désactivé. Contacte le support O’Passage.';
    case 'account-exists-with-different-credential':
      return 'Un compte existe déjà avec cet email. Utilise son mode de connexion habituel.';
    case 'credential-already-in-use':
      return 'Ce numéro est déjà associé à un autre compte.';
    case 'operation-not-allowed':
      return 'Cette méthode de vérification est temporairement indisponible.';
    case 'invalid-credential':
      return 'La vérification a échoué. Recommence la procédure.';
    default:
      return 'La vérification a échoué. Réessaie dans quelques instants.';
  }
}

String _platformCodeMessage(String code, String? details) {
  final normalized = code.toLowerCase();
  final rawDetails = details?.toLowerCase() ?? '';
  if (normalized.contains('network') || rawDetails.contains('network')) {
    return 'Aucune connexion internet. Vérifie le réseau du téléphone.';
  }
  if (normalized.contains('cancel')) {
    return 'Connexion annulée.';
  }
  if (normalized == 'sign_in_failed' ||
      normalized.contains('developer_error') ||
      rawDetails.contains('api: 10') ||
      rawDetails.contains('api10')) {
    return 'Connexion Google indisponible sur cet appareil. Utilise ton email ou réessaie plus tard.';
  }
  return 'Connexion Google impossible pour le moment. Réessaie plus tard.';
}
