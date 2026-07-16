/// Hierarchie des erreurs metier.
/// Utilise dans les use cases : `Either<Failure, T>`
abstract class Failure {
  final String message;
  const Failure(this.message);
}

/// Le telephone n'a aucun acces reseau actif.
class NetworkFailure extends Failure {
  const NetworkFailure([
    super.message =
        'Aucune connexion internet. Vérifie le réseau du téléphone.',
  ]);
}

/// Le serveur n'a pas repondu dans le delai imparti.
class TimeoutFailure extends Failure {
  const TimeoutFailure([
    super.message =
        'Le serveur met trop de temps à répondre. Réessaie dans quelques instants.',
  ]);
}

/// Erreur serveur (5xx)
class ServerFailure extends Failure {
  const ServerFailure([
    super.message =
        'Le serveur O’Passage est temporairement indisponible. Réessaie plus tard.',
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
