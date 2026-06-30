# O'Passage

Application mobile de réservation — Flutter (iOS & Android).

## Prérequis

- Flutter >= 3.0.0 / Dart >= 3.0.0
- Un backend O'Passage démarré et accessible

## Lancer l'application

### Développement (serveur local)

```bash
flutter run \
  --dart-define=ENV=dev \
  --dart-define=API_BASE_URL=http://192.168.X.X:8080/api
```

Remplace `192.168.X.X` par l'IP locale de ta machine sur laquelle tourne le backend.

### Production

```bash
# APK Android
flutter build apk \
  --dart-define=ENV=prod \
  --dart-define=API_BASE_URL=https://VOTRE_DOMAINE/api

# iOS
flutter build ipa \
  --dart-define=ENV=prod \
  --dart-define=API_BASE_URL=https://VOTRE_DOMAINE/api
```

> **Important** : ne jamais builder sans `--dart-define=API_BASE_URL`. Sans ce paramètre, le defaultValue de développement (`192.168.1.30`) sera compilé dans le binaire de production.

## Variables d'environnement (--dart-define)

| Variable | Obligatoire | Description | Exemple |
|---|---|---|---|
| `API_BASE_URL` | Oui | URL de base de l'API backend (avec `/api`) | `https://VOTRE_DOMAINE/api` |
| `ENV` | Non | Environnement courant (`dev` ou `prod`) | `prod` |
| `APP_NAME` | Non | Nom de l'application | `O'Passage` |

Ces variables sont résolues à la compilation via `AppConfig` (`lib/core/config/app_config.dart`). Aucun fichier `.env` n'est nécessaire.

## Architecture

```
lib/
├── core/
│   ├── api/          # Dio + AuthInterceptor (refresh JWT automatique)
│   ├── auth/         # SessionManager — source unique de vérité auth
│   ├── config/       # AppConfig — variables d'environnement
│   ├── router/       # GoRouter + SplashPage + transitions
│   ├── security/     # BiometricService
│   ├── storage/      # SecureStorageService — tokens chiffrés
│   ├── theme/        # AppColors, AppTextStyles
│   └── utils/        # ImageUrl, ToastService
├── features/
│   ├── auth/         # Login (datasource, DTO, repository, UI)
│   ├── home/         # Listing chambres (datasource, DTO, domain, UI)
│   └── security/     # Biometric unlock + dialog setup
└── shared/           # Modèles partagés (User, Failure, ApiResponse)
```

## Commandes utiles

```bash
# Installer les dépendances
flutter pub get

# Régénérer les fichiers générés (freezed, json_serializable, riverpod)
dart run build_runner build --delete-conflicting-outputs

# Analyser le code
flutter analyze

# Lancer les tests
flutter test
```
