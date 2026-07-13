import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:opassage/core/router/app_router.dart';
import 'package:opassage/core/theme/app_theme.dart';
import 'package:opassage/core/utils/toast_service.dart';
import 'package:opassage/core/widgets/detail_back_handler.dart';
import 'package:opassage/features/hote/presentation/widgets/hote_page_header.dart';

class HoteHelpAccountPage extends StatelessWidget {
  const HoteHelpAccountPage({super.key});

  @override
  Widget build(BuildContext context) {
    return DetailBackHandler(
      fallbackRoute: AppRoutes.hoteProfileTab,
      child: Scaffold(
        backgroundColor: const Color(0xFFF6F4FB),
        body: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            const SliverToBoxAdapter(
              child: HotePageHeader(
                title: 'Aide et gestion de compte',
                fallbackRoute: AppRoutes.hoteProfileTab,
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(24, 28, 24, 42),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                const SizedBox(height: 32),
                const _SectionTitle('AIDE'),
                const SizedBox(height: 8),
                _MenuGroup(
                  items: [
                    _HelpItem(
                      icon: Icons.location_on_outlined,
                      label: 'Ou nous trouver ?',
                      onTap: () => ToastService.info(
                        context,
                        'Localisation bientot disponible',
                      ),
                    ),
                    _HelpItem(
                      icon: Icons.phone_outlined,
                      label: 'Nous contacter',
                      onTap: () => context.push(AppRoutes.contactUs),
                    ),
                    _HelpItem(
                      icon: Icons.help_outline,
                      label: 'A propos',
                      onTap: () => context.push(AppRoutes.legal),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                const _SectionTitle('MON COMPTE'),
                const SizedBox(height: 8),
                _MenuGroup(
                  items: [
                    _HelpItem(
                      icon: Icons.person_outline,
                      label: 'Gestion de compte',
                      onTap: () => context.push(AppRoutes.accountSettings),
                    ),
                    _HelpItem(
                      icon: Icons.thumb_up_alt_outlined,
                      label: "Note l'application",
                      onTap: () => context.push(AppRoutes.rateApp),
                    ),
                    _HelpItem(
                      icon: Icons.card_giftcard_outlined,
                      label: 'Incentives',
                      onTap: () => ToastService.info(
                        context,
                        'Incentives bientot disponible',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                const _ReferralCard(),
                const SizedBox(height: 36),
                SizedBox(
                  width: double.infinity,
                  height: 58,
                  child: ElevatedButton(
                    onPressed: () => ToastService.info(
                      context,
                      'Parrainage bientot disponible',
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: AppColors.accent,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      textStyle: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    child: const Text("J'invite mon ami(e)"),
                  ),
                ),
                const SizedBox(height: 34),
                Center(
                  child: TextButton(
                    onPressed: () => ToastService.info(
                      context,
                      'Suppression de compte bientot disponible',
                    ),
                    child: const Text(
                      'Supprimer mon compte',
                      style: TextStyle(
                        color: AppColors.primary,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;

  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        color: AppColors.primary,
        fontSize: 17,
        fontWeight: FontWeight.w900,
      ),
    );
  }
}

class _MenuGroup extends StatelessWidget {
  final List<_HelpItem> items;

  const _MenuGroup({required this.items});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFFCF5DE),
        borderRadius: BorderRadius.circular(16),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
      child: Column(
        children: [
          for (var index = 0; index < items.length; index++) ...[
            _HelpTile(item: items[index]),
            if (index != items.length - 1)
              const Divider(height: 1, color: Color(0xFFD8D2CE)),
          ],
        ],
      ),
    );
  }
}

class _HelpItem {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _HelpItem({
    required this.icon,
    required this.label,
    required this.onTap,
  });
}

class _HelpTile extends StatelessWidget {
  final _HelpItem item;

  const _HelpTile({required this.item});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: item.onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 18),
        child: Row(
          children: [
            SizedBox(
              width: 46,
              child: Icon(item.icon, color: AppColors.primary, size: 29),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                item.label,
                style: const TextStyle(
                  color: AppColors.primary,
                  fontSize: 19,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const Icon(
              Icons.chevron_right,
              color: AppColors.primary,
              size: 28,
            ),
          ],
        ),
      ),
    );
  }
}

class _ReferralCard extends StatelessWidget {
  const _ReferralCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(22, 34, 22, 34),
      decoration: BoxDecoration(
        color: const Color(0xFFFCF5DE),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Container(
            width: 82,
            height: 82,
            decoration: const BoxDecoration(
              color: AppColors.primary,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.card_giftcard,
              color: AppColors.accent,
              size: 42,
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'Parrainage',
            style: TextStyle(
              color: AppColors.primary,
              fontSize: 23,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 22),
          const Text(
            'Je partage mon code parrainage\net je gagne 1000 FCFA',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.primary,
              fontSize: 17,
              fontWeight: FontWeight.w800,
              height: 1.1,
            ),
          ),
          const SizedBox(height: 28),
          const Text(
            "Pour beneficier de ton bonus, toi et ton ami(e)\ndevez avoir consomme chacun une reservation\nd'un montant de 15000 FCFA",
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 13,
              fontWeight: FontWeight.w500,
              height: 1.25,
            ),
          ),
        ],
      ),
    );
  }
}
