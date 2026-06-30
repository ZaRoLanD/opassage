/// Hierarchie des erreurs metier.
/// Utilise dans les use cases : `Either<Failure, T>`
abstract class Failure {
  final String message;
  const Failure(this.message);
}

/// Erreur reseau (pas de connexion, timeout)
class NetworkFailure extends Failure {
  const NetworkFailure([
    super.message = 'Erreur reseau. Verifiez votre connexion.',
  ]);
}

/// Erreur serveur (5xx)
class ServerFailure extends Failure {
  const ServerFailure([
    super.message = 'Erreur serveur. Reessayez plus tard.',
  ]);
}

/// Erreur d'authentification (mauvais credentials, token expire)
class AuthFailure extends Failure {
  const AuthFailure([
    super.message = 'Email ou mot de passe incorrect.',
  ]);
}

/// Erreur de validation (champs invalides)
class ValidationFailure extends Failure {
  const ValidationFailure(super.message);
}

/// Erreur API metier
class ApiFailure extends Failure {
  final String? errorCode;

  const ApiFailure(
    super.message, {
    this.errorCode,
  });
}

/// Erreur inconnue
class UnknownFailure extends Failure {
  const UnknownFailure([
    super.message = 'Une erreur est survenue.',
  ]);
}
