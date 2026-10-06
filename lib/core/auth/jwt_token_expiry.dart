import 'dart:convert';

/// Un refresh token expiré ne peut pas être renouvelé. En cas de jeton
/// illisible, on demande une nouvelle connexion au lieu de boucler sur l'API.
bool isJwtExpired(String token, {DateTime? now}) {
  try {
    final parts = token.split('.');
    if (parts.length != 3) return true;

    final payload = jsonDecode(
      utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))),
    );
    if (payload is! Map<String, dynamic>) return true;

    final expiresAt = payload['exp'];
    if (expiresAt is! num) return true;

    final currentSeconds =
        (now ?? DateTime.now()).millisecondsSinceEpoch ~/ 1000;
    return expiresAt <= currentSeconds;
  } catch (_) {
    return true;
  }
}
