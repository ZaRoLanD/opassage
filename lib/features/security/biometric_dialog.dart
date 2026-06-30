import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:opassage/core/security/biometric_provider.dart';
import 'package:opassage/core/theme/app_theme.dart';

class BiometricSetupDialog extends ConsumerWidget {
  const BiometricSetupDialog({super.key});

  /// Affiche le dialog uniquement si :
  /// - biométrie disponible sur l'appareil
  /// - setup jamais complété (ni Activer ni Plus tard cliqué)
  static Future<void> showIfNeeded(BuildContext context, WidgetRef ref) async {
    final service = ref.read(biometricServiceProvider);

    final available = await service.isAvailable();
    if (!available) return;

    // Ne plus afficher si l'utilisateur a déjà répondu
    final setupCompleted = await service.isSetupCompleted();
    if (setupCompleted) return;

    if (!context.mounted) return;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const BiometricSetupDialog(),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final service = ref.read(biometricServiceProvider);

    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
      ),
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Icône
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.fingerprint,
                color: AppColors.primary,
                size: 40,
              ),
            ),
            const SizedBox(height: 20),

            // Titre
            const Text(
              'Activer la biométrie',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),

            // Description
            const Text(
              "Activez Face ID ou votre empreinte digitale pour accéder rapidement à O'Passage sans saisir votre mot de passe.",
              style: TextStyle(
                fontSize: 14,
                color: AppColors.textSecondary,
                height: 1.5,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 28),

            // Bouton Activer
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: () async {
                  final success = await service.authenticate();
                  if (success) {
                    // Succès → activer + marquer setup terminé
                    await service.enable();
                    if (context.mounted) Navigator.of(context).pop();
                  } else {
                    // Annulation — on affiche un message sans fermer définitivement
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            "La biométrie n'a pas été activée. Vous pourrez réessayer ultérieurement.",
                          ),
                          duration: Duration(seconds: 3),
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    }
                    // L'utilisateur reverra la proposition au prochain lancement
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: AppColors.accent,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  elevation: 0,
                ),
                child: const Text(
                  'Activer',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Bouton Plus tard — marque setup_completed pour ne plus afficher
            TextButton(
              onPressed: () async {
                await service.dismissSetup();
                if (context.mounted) Navigator.of(context).pop();
              },
              child: const Text(
                'Plus tard',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 14,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
