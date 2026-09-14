/// Clés utilisées dans les préférences locales pour le verrouillage système.
/// Centralisées ici pour éviter les typos éparpillées dans le code.
abstract class BiometricKeys {
  static const biometricEnabled = 'biometric_enabled';
  // true dès que l'utilisateur a répondu (Activer ou Plus tard)
  static const biometricSetupCompleted = 'biometric_setup_completed';
}
