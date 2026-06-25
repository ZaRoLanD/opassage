/// Hiérarchie des erreurs métier.
/// Utilisé dans les use cases : Either<Failure, T>
abstract class Failure {
  final String message;
  const Failure(this.message);
}

/// Erreur réseau (pas de connexion, timeout)
class NetworkFailure extends Failure {
  const NetworkFailure([super.message = 'Erreur réseau. Vérifiez votre connexion.']);
}

/// Erreur serveur (5xx)
class ServerFailure extends Failure {
  const ServerFailure([super.message = 'Erreur serveur. Réessayez plus tard.']);
}

/// Erreur d'authentification (mauvais credentials, token expiré)
class AuthFailure extends Failure {
  const AuthFailure([super.message = 'Email ou mot de passe incorrect.']);
}

/// Erreur métier retournée par le backend (success: false)
class ApiFailure extends Failure {
  final String? errorCode;
  const ApiFailure(super.message, {this.errorCode});
}

/// Erreur inconnue
class UnknownFailure extends Failure {
  const UnknownFailure([super.message = 'Une erreur inattendue est survenue.']);
}