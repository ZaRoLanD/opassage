import 'package:opassage/shared/models/user.dart';

/// Resultat metier d'un login reussi.
/// Retourne par LoginUseCase : `Either<Failure, AuthSession>`
class AuthSession {
  final User user;
  final String accessToken;
  final String refreshToken;

  const AuthSession({
    required this.user,
    required this.accessToken,
    required this.refreshToken,
  });
}
