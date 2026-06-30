/// Configuration de l'application selon l'environnement.
/// Injectée via --dart-define au moment du build.
///
/// Développement :
///   flutter run --dart-define=ENV=dev --dart-define=API_BASE_URL=http://192.168.1.30:8080/api
///
/// Production :
///   flutter build apk --dart-define=ENV=prod --dart-define=API_BASE_URL=https://api.opassage.com/api
abstract class AppConfig {
  static const String _definedApiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: '',
  );

  /// URL de base de l'API
  /// Utilisé uniquement si --dart-define n'est pas fourni.
  static String get apiBaseUrl => _definedApiBaseUrl.isNotEmpty
      ? _definedApiBaseUrl
      : 'http://192.168.1.30:8080/api';

  /// Nom de l'application
  static const String appName = String.fromEnvironment(
    'APP_NAME',
    defaultValue: "O'Passage",
  );

  /// Environnement courant : 'dev' ou 'prod'
  static const String environment = String.fromEnvironment(
    'ENV',
    defaultValue: 'dev',
  );

  static bool get isProduction => environment == 'prod';
  static bool get isDevelopment => environment == 'dev';

  static void validateForCurrentEnvironment() {
    if (isProduction && _definedApiBaseUrl.isEmpty) {
      throw StateError(
        'API_BASE_URL est obligatoire pour un build de production',
      );
    }
  }

  /// Racine du serveur sans /api — pour les URLs de photos
  static String get serverRoot => apiBaseUrl.replaceFirst(RegExp(r'/api$'), '');
}
