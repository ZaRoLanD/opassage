import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:opassage/core/router/app_router.dart';
import 'package:opassage/core/theme/app_theme.dart';
import 'package:opassage/core/widgets/detail_back_handler.dart';
import 'package:opassage/features/support/presentation/providers/support_contact_providers.dart';

class ContactUsPage extends ConsumerWidget {
  const ContactUsPage({super.key});

  // Repli utilisé tant que les coordonnées du support n'ont pas
  // encore été chargées (ou en cas d'échec) — les vraies valeurs
  // sont administrées via PUT /api/admin/support-contact.
  static const _fallbackPhone = '+2250700000000';
  static const _fallbackEmail = 'support@opassage.com';
  static const _fallbackWhatsapp = '2250700000000';

  Future<void> _launch(BuildContext context, Uri uri) async {
    bool launched = false;
    try {
      launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      launched = false;
    }
    if (!launched && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Impossible d'ouvrir l'application")),
      );
    }
  }

  Uri _whatsappUri(String number, {String? message}) {
    final normalizedNumber = number.replaceAll(RegExp(r'[^0-9]'), '');
    return Uri.https(
      'wa.me',
      '/$normalizedNumber',
      message == null ? null : <String, String>{'text': message},
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final contactAsync = ref.watch(supportContactProvider);
    final contact = contactAsync.value;

    final phone = contact?.phoneNumber?.isNotEmpty == true
        ? contact!.phoneNumber!
        : _fallbackPhone;
    final email =
        contact?.email?.isNotEmpty == true ? contact!.email! : _fallbackEmail;
    final whatsapp = contact?.whatsappNumber?.isNotEmpty == true
        ? contact!.whatsappNumber!
        : _fallbackWhatsapp;

    return DetailBackHandler(
      fallbackRoute: AppRoutes.accountSettings,
      child: Scaffold(
        backgroundColor: const Color(0xFFF5F3FB),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 40),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    SizedBox(
                      width: 48,
                      height: 48,
                      child: OutlinedButton(
                        onPressed: () =>
                            context.goBack(AppRoutes.accountSettings),
                        style: OutlinedButton.styleFrom(
                          padding: EdgeInsets.zero,
                          side: const BorderSide(
                              color: AppColors.primary, width: 2),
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
                    const Expanded(
                      child: Text(
                        'Nous contacter',
                        style: TextStyle(
                          color: AppColors.primary,
                          fontSize: 24,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 28),
                const Text(
                  'Tu peux nous appeler, si tu rencontres une difficulté '
                  'ou si tu veux nous aider à améliorer le service.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.primary,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 32),
                Center(
                  child: Container(
                    width: double.infinity,
                    constraints:
                        const BoxConstraints(maxWidth: 320, minHeight: 220),
                    decoration: const BoxDecoration(
                      color: AppColors.primary,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.support_agent,
                      color: AppColors.accent,
                      size: 90,
                    ),
                  ),
                ),
                const SizedBox(height: 32),
                _ContactButton(
                  icon: Icons.call,
                  label: 'Appeler le service client',
                  filled: true,
                  onTap: () => _launch(
                    context,
                    Uri(scheme: 'tel', path: phone),
                  ),
                ),
                const SizedBox(height: 14),
                _ContactButton(
                  icon: Icons.mail_outline,
                  label: 'Envoyer un Email',
                  filled: true,
                  onTap: () => _launch(
                    context,
                    Uri(
                      scheme: 'mailto',
                      path: email,
                      query: 'subject=Support O\'Passage',
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                _ContactButton(
                  icon: Icons.chat_outlined,
                  label: 'Contacter le service client par whatsApp',
                  filled: false,
                  onTap: () => _launch(
                    context,
                    _whatsappUri(whatsapp),
                  ),
                ),
                const SizedBox(height: 14),
                _ContactButton(
                  icon: Icons.help_outline,
                  label: 'FAQ & Poser une question',
                  filled: false,
                  onTap: () => context.push(AppRoutes.supportQuestions),
                ),
                const SizedBox(height: 14),
                _ContactButton(
                  icon: Icons.bug_report_outlined,
                  label: 'Signaler un bug',
                  filled: true,
                  color: const Color(0xFFE5484D),
                  onTap: () => _launch(
                    context,
                    _whatsappUri(
                      whatsapp,
                      message: 'Bonjour, je souhaite signaler un bug dans '
                          "l'application O'Passage.",
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ContactButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool filled;
  final Color? color;
  final VoidCallback onTap;

  const _ContactButton({
    required this.icon,
    required this.label,
    required this.filled,
    required this.onTap,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final baseColor = color ?? AppColors.primary;

    return SizedBox(
      width: double.infinity,
      height: 52,
      child: filled
          ? ElevatedButton.icon(
              onPressed: onTap,
              icon: Icon(icon, size: 20),
              label: Text(
                label,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: baseColor,
                foregroundColor: AppColors.accent,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                elevation: 0,
              ),
            )
          : OutlinedButton.icon(
              onPressed: onTap,
              icon: Icon(icon, size: 20, color: baseColor),
              label: Text(
                label,
                style: TextStyle(
                  color: baseColor,
                  fontWeight: FontWeight.w700,
                ),
              ),
              style: OutlinedButton.styleFrom(
                side: BorderSide(color: baseColor),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
    );
  }
}
