import 'package:opassage/core/config/app_config.dart';

/// Résout les URLs d'images du backend.
/// Remplace localhost par l'adresse réelle du serveur
/// et encode les caractères spéciaux dans le nom de fichier.
abstract class ImageUrl {
  static String? resolve(String? url) {
    if (url == null || url.trim().isEmpty) return null;

    // Remplacer localhost par l'adresse réelle
    String resolved = url;
    if (url.contains('localhost')) {
      resolved = url.replaceFirst(
        RegExp(r'http://localhost:\d+'),
        AppConfig.serverRoot,
      );
    }

    // Encoder les caractères spéciaux dans le chemin
    // en préservant les slashes et le protocole
    final uri = Uri.parse(resolved);
    final encodedPath = uri.pathSegments
        .map((segment) => Uri.encodeComponent(segment))
        .join('/');

    final port = uri.hasPort ? ':${uri.port}' : '';
    // Les URLs Firebase Storage contiennent notamment `alt=media` et un
    // jeton d'accès après `?`. Il faut impérativement les conserver : sans
    // eux, l'image existe dans Firebase mais devient inaccessible à l'app.
    final query = uri.hasQuery ? '?${uri.query}' : '';
    final fragment = uri.hasFragment ? '#${uri.fragment}' : '';
    return '${uri.scheme}://${uri.host}$port/$encodedPath$query$fragment';
  }
}
