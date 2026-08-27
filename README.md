# O'Passage

Application mobile Flutter de réservation d'hébergements pour Android et iOS.

## Prérequis

- Flutter et Dart compatibles avec le `pubspec.yaml`
- Android SDK 36 et NDK `28.2.13676358`
- Un backend O'Passage accessible

## Lancement local

```powershell
flutter pub get
flutter run --dart-define=ENV=dev `
  --dart-define=API_BASE_URL=http://192.168.X.X:8080/api
```

Remplace `192.168.X.X` par l'adresse IPv4 du poste qui exécute le backend. Un
téléphone physique ne peut pas joindre le serveur du PC avec `127.0.0.1`.

## APK de test optimisés

```powershell
flutter build apk --release --split-per-abi --obfuscate `
  --split-debug-info=build\symbols\release `
  --tree-shake-icons `
  --dart-define=ENV=prod `
  --dart-define=API_BASE_URL=https://opassage-backend.onrender.com/api
```

Les APK sont créés dans `build/app/outputs/flutter-apk/` :

- `app-arm64-v8a-release.apk` : téléphones Android récents ;
- `app-armeabi-v7a-release.apk` : anciens appareils 32 bits ;
- `app-x86_64-release.apk` : principalement les émulateurs.

Conserve le dossier `build/symbols/` en lieu sûr : il est nécessaire pour
symboliser les erreurs d'une version obfusquée. Il ne doit pas être distribué
avec l'APK.

## Authentification et OTP

- OTP téléphone : message WhatsApp NoraSend à quatre chiffres ;
- OTP email : email transactionnel NoraSend à quatre chiffres ;
- après vérification du contact, l'utilisateur saisit son code de sécurité ;
- l'empreinte digitale peut ensuite être activée pour les ouvertures suivantes.

Les secrets NoraSend restent exclusivement dans le backend. Aucune clé API de
messagerie ne doit être intégrée dans l'application Flutter.

## Commandes utiles

```powershell
flutter analyze
flutter test
dart run build_runner build --delete-conflicting-outputs
```

Ne compile jamais une version distribuable sans fournir `API_BASE_URL` avec
`--dart-define`.
