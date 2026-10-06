import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:opassage/core/router/app_router.dart';
import 'package:opassage/core/security/biometric_provider.dart';
import 'package:opassage/core/theme/app_theme.dart';
import 'package:opassage/core/widgets/opasseur_header_surface.dart';
import 'package:opassage/core/widgets/detail_back_handler.dart';

class AccountSettingsPage extends ConsumerStatefulWidget {
  const AccountSettingsPage({super.key});

  @override
  ConsumerState<AccountSettingsPage> createState() =>
      _AccountSettingsPageState();
}

class _AccountSettingsPageState extends ConsumerState<AccountSettingsPage> {
  static const _background = Color(0xFFF5F3FB);

  bool _isCheckingBiometric = false;

  Future<void> _toggleAccessCode() async {
    if (_isCheckingBiometric) return;
    setState(() => _isCheckingBiometric = true);

    final service = ref.read(biometricServiceProvider);
    try {
      final available = await service.isAvailable();
      if (!available) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              "Aucun verrouillage sécurisé (empreinte, visage, PIN ou schéma) n'est configuré sur cet appareil.",
            ),
          ),
        );
        return;
      }

      final alreadyEnabled = await service.isEnabled();

      if (alreadyEnabled) {
        await service.disable();
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Code d'accès désactivé")),
        );
        return;
      }

      final success = await service.authenticate();
      if (success) {
        await service.enable();
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Code d'accès activé")),
        );
      } else {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("L'activation a été annulée."),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isCheckingBiometric = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return DetailBackHandler(
      fallbackRoute: AppRoutes.profile,
      child: Scaffold(
        backgroundColor: _background,
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 40),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                OpasseurHeaderSurface(
                  bottomSpacing: 12,
                  child: _SettingsHeader(
                    onBack: () => context.goBack(AppRoutes.profile),
                  ),
                ),
                const SizedBox(height: 28),
                _SettingsTile(
                  icon: Icons.manage_accounts_outlined,
                  title: 'Modification profil',
                  subtitle: 'Mets à jour tes informations personnelles',
                  onTap: () => context.push(AppRoutes.editProfile),
                ),
                const SizedBox(height: 16),
                _SettingsTile(
                  icon: Icons.lock_outline,
                  title: 'Modification Mot de passe',
                  subtitle: 'Change ton code de sécurité à 4 chiffres',
                  onTap: () => context.push(AppRoutes.changePassword),
                ),
                const SizedBox(height: 16),
                _SettingsTile(
                  icon: Icons.vpn_key_outlined,
                  title: "Accès rapide sécurisé",
                  subtitle:
                      'Utilise le verrouillage de ton téléphone pour ouvrir l’appli',
                  isLoading: _isCheckingBiometric,
                  onTap: _toggleAccessCode,
                ),
                const SizedBox(height: 16),
                _SettingsTile(
                  icon: Icons.star_border,
                  title: 'Note ton application',
                  subtitle: 'Partage ton avis sur les stores',
                  onTap: () => context.push(AppRoutes.rateApp),
                ),
                const SizedBox(height: 16),
                _SettingsTile(
                  icon: Icons.support_agent_outlined,
                  title: 'Nous contacter',
                  subtitle: 'Besoin d\'aide ou envie de nous écrire ?',
                  onTap: () => context.push(AppRoutes.contactUs),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SettingsHeader extends StatelessWidget {
  final VoidCallback onBack;

  const _SettingsHeader({required this.onBack});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: 48,
          height: 48,
          child: OutlinedButton(
            onPressed: onBack,
            style: OutlinedButton.styleFrom(
              padding: EdgeInsets.zero,
              side: const BorderSide(color: AppColors.primary, width: 2),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            child: const Icon(
              Icons.arrow_back_ios_new,
              color: AppColors.primary,
              size: 20,
            ),
          ),
        ),
        const SizedBox(width: 16),
        const Text(
          'Mon profil',
          style: TextStyle(
            color: AppColors.primary,
            fontSize: 22,
            fontWeight: FontWeight.w900,
          ),
        ),
      ],
    );
  }
}

class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool isLoading;

  const _SettingsTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFFFBF2D6),
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: isLoading ? null : onTap,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
          child: Row(
            children: [
              Icon(icon, color: AppColors.primary, size: 26),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: TextStyle(
                        color: AppColors.primary.withValues(alpha: 0.8),
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              isLoading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.primary,
                      ),
                    )
                  : const Icon(
                      Icons.chevron_right,
                      color: AppColors.primary,
                      size: 24,
                    ),
            ],
          ),
        ),
      ),
    );
  }
}
