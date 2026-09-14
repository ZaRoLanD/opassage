import 'package:flutter/foundation.dart';

/// Configuration de l'application selon l'environnement.
/// Injectée via --dart-define au moment du build.
///
/// Développement :
///   flutter run --dart-define=ENV=dev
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
      : kReleaseMode
          ? 'https://opassage-backend.onrender.com/api'
          : 'http://192.168.1.3:8080/api';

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

  static bool get isProduction => environment == 'prod' || kReleaseMode;
  static bool get isDevelopment => environment == 'dev';

  static void validateForCurrentEnvironment() {
    // Une release sans --dart-define reste volontairement reliée à Render.
    // Cela évite qu'un APK distribuable tente de joindre l'adresse locale de
    // développement et affiche à tort un délai d'attente serveur.
  }

  /// Racine du serveur sans /api — pour les URLs de photos
  static String get serverRoot => apiBaseUrl.replaceFirst(RegExp(r'/api$'), '');
}
