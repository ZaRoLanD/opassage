import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:opassage/core/api/dio_provider.dart';
import 'package:opassage/core/router/app_router.dart';
import 'package:opassage/core/theme/app_theme.dart';
import 'package:opassage/core/utils/image_url.dart';
import 'package:opassage/core/utils/toast_service.dart';
import 'package:opassage/features/hote/domain/models/host_models.dart';
import 'package:opassage/features/hote/presentation/providers/hote_providers.dart';

final _fcfa = NumberFormat('#,##0', 'fr_FR');

/// Home Hôte — fidèle à la maquette : header violet (salutation +
/// badge Hôte), carte wallet masquable, statistiques avec taux
/// d'acceptation, actions rapides, carrousel d'établissements.
class HoteHomePage extends ConsumerStatefulWidget {
  const HoteHomePage({super.key});

  @override
  ConsumerState<HoteHomePage> createState() => _HoteHomePageState();
}

class _HoteHomePageState extends ConsumerState<HoteHomePage> {
  bool _balanceVisible = false;

  Future<void> _refresh() async {
    ref.invalidate(hoteWalletBalanceProvider);
    ref.invalidate(hoteStatsProvider);
    ref.invalidate(hoteEstablishmentsProvider);
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(sessionManagerProvider).currentUser;
    final balance = ref.watch(hoteWalletBalanceProvider);
    final stats = ref.watch(hoteStatsProvider);
    final establishments = ref.watch(hoteEstablishmentsProvider);

    return RefreshIndicator(
      onRefresh: _refresh,
      color: AppColors.primary,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(
            child: _Header(
              firstName: user?.firstName ?? 'Hôte',
              photoUrl: ImageUrl.resolve(user?.profilePhotoUrl),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                Transform.translate(
                  offset: const Offset(0, -36),
                  child: _WalletCard(
                    balance: balance.valueOrNull,
                    visible: _balanceVisible,
                    onToggle: () =>
                        setState(() => _balanceVisible = !_balanceVisible),
                  ),
                ),
                const _SectionTitle('Mes réalisations'),
                const SizedBox(height: 8),
                _StatsCard(stats: stats.valueOrNull),
                const SizedBox(height: 20),
                const _SectionTitle('Actions rapides'),
                const SizedBox(height: 8),
                const _QuickActions(),
                const SizedBox(height: 20),
                const _SectionTitle('Mes espaces'),
                const SizedBox(height: 8),
                _EstablishmentsCarousel(
                  establishments: establishments.valueOrNull,
                ),
                const SizedBox(height: 8),
              ]),
            ),
          ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final String firstName;
  final String? photoUrl;

  const _Header({required this.firstName, this.photoUrl});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 52),
      decoration: const BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(28),
          bottomRight: Radius.circular(28),
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Row(
          children: [
            CircleAvatar(
              radius: 26,
              backgroundColor: AppColors.primaryLight,
              backgroundImage:
                  photoUrl != null ? NetworkImage(photoUrl!) : null,
              child: photoUrl == null
                  ? const Icon(Icons.person, color: AppColors.white)
                  : null,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Bonjour $firstName',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.accent,
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const Row(
                    children: [
                      Icon(Icons.star_border,
                          color: AppColors.accent, size: 16),
                      SizedBox(width: 4),
                      Text(
                        'Hôte',
                        style: TextStyle(
                          color: AppColors.accent,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            IconButton(
              onPressed: () => context.push(AppRoutes.contactUs),
              icon: const Icon(Icons.support_agent,
                  color: AppColors.accent, size: 26),
            ),
            IconButton(
              onPressed: () => context.push(AppRoutes.notifications),
              icon: const Icon(Icons.notifications_none,
                  color: AppColors.accent, size: 26),
            ),
          ],
        ),
      ),
    );
  }
}

class _WalletCard extends StatelessWidget {
  final WalletBalance? balance;
  final bool visible;
  final VoidCallback onToggle;

  const _WalletCard({
    required this.balance,
    required this.visible,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    final amount = balance?.availableBalance;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.35),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              GestureDetector(
                onTap: onToggle,
                child: Icon(
                  visible ? Icons.visibility : Icons.visibility_off,
                  color: AppColors.accent,
                  size: 20,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  amount == null
                      ? '•••'
                      : visible
                          ? '${_fcfa.format(amount)} FCFA'
                          : '********* FCFA',
                  style: const TextStyle(
                    color: AppColors.accent,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Solde disponible',
            style: TextStyle(
              color: AppColors.white.withValues(alpha: 0.8),
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.white,
                    foregroundColor: AppColors.primary,
                  ),
                  onPressed: () => context.push(AppRoutes.hoteScanner),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Encaisser'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.white,
                    side: BorderSide(
                        color: AppColors.white.withValues(alpha: 0.6)),
                  ),
                  onPressed: () => context.go(AppRoutes.hoteWalletTab),
                  icon: const Icon(Icons.receipt_long, size: 18),
                  label: const Text('Transactions'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatsCard extends StatelessWidget {
  final HostStats? stats;

  const _StatsCard({required this.stats});

  @override
  Widget build(BuildContext context) {
    final s = stats;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: s == null
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: CircularProgressIndicator(color: AppColors.primary),
              ),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _StatChip(
                      label: 'Reçues',
                      value: s.total,
                      color: AppColors.primary,
                    ),
                    _StatChip(
                      label: 'En attente',
                      value: s.pending,
                      color: AppColors.accentDark,
                    ),
                    _StatChip(
                      label: 'Confirmées',
                      value: s.confirmed,
                      color: const Color(0xFF1B9E77),
                    ),
                    _StatChip(
                      label: 'Rejetées',
                      value: s.rejected,
                      color: AppColors.grey,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text.rich(
                  TextSpan(
                    text: "Taux d'acceptation : ",
                    style: const TextStyle(
                      fontSize: 15,
                      color: AppColors.textSecondary,
                    ),
                    children: [
                      TextSpan(
                        text: s.acceptanceRate == null
                            ? '—'
                            : '${s.acceptanceRate} %',
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}

class _StatChip extends StatelessWidget {
  final String label;
  final int value;
  final Color color;

  const _StatChip({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            '$value',
            style: TextStyle(
              color: color,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style:
              const TextStyle(fontSize: 12, color: AppColors.textSecondary),
        ),
      ],
    );
  }
}

class _QuickActions extends StatelessWidget {
  const _QuickActions();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _ActionTile(
            icon: Icons.event_note_outlined,
            label: 'Voir mes réservations',
            onTap: () => context.go(AppRoutes.hoteReservationsTab),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _ActionTile(
            icon: Icons.qr_code_scanner,
            label: 'Scanner & encaisser',
            onTap: () => context.push(AppRoutes.hoteScanner),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _ActionTile(
            icon: Icons.add_home_outlined,
            label: 'Ajouter un espace',
            onTap: () => ToastService.info(
                context, 'Gestion des espaces — bientôt disponible'),
          ),
        ),
      ],
    );
  }
}

class _ActionTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _ActionTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        height: 92,
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: AppColors.primary, size: 26),
            const SizedBox(height: 8),
            Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EstablishmentsCarousel extends StatelessWidget {
  final List<HostEstablishment>? establishments;

  const _EstablishmentsCarousel({required this.establishments});

  @override
  Widget build(BuildContext context) {
    final items = establishments;
    if (items == null) {
      return const SizedBox(
        height: 120,
        child: Center(
            child: CircularProgressIndicator(color: AppColors.primary)),
      );
    }
    if (items.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Column(
          children: [
            Icon(Icons.home_work_outlined,
                color: AppColors.grey, size: 36),
            SizedBox(height: 8),
            Text(
              "Tu n'as pas encore d'espace enregistré.\nAjoute ton premier établissement pour recevoir des réservations.",
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
            ),
          ],
        ),
      );
    }

    return SizedBox(
      height: 128,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: items.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (context, i) => _EstablishmentCard(items[i]),
      ),
    );
  }
}

class _EstablishmentCard extends StatelessWidget {
  final HostEstablishment establishment;

  const _EstablishmentCard(this.establishment);

  (String, Color) get _statusChip => switch (establishment.validationStatus) {
        'APPROVED' => ('Validé', const Color(0xFF1B9E77)),
        'REJECTED' => ('Rejeté', Colors.redAccent),
        _ => ('En validation', AppColors.accentDark),
      };

  @override
  Widget build(BuildContext context) {
    final photo = ImageUrl.resolve(establishment.coverPhotoUrl);
    final (statusLabel, statusColor) = _statusChip;
    return Container(
      width: 290,
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      clipBehavior: Clip.antiAlias,
      child: Row(
        children: [
          SizedBox(
            width: 100,
            height: double.infinity,
            child: photo != null
                ? Image.network(photo, fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => const _PhotoFallback())
                : const _PhotoFallback(),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    establishment.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w700,
                      fontSize: 14.5,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    [establishment.neighborhood, establishment.city]
                        .whereType<String>()
                        .join(', '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 12, color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      statusLabel,
                      style: TextStyle(
                        color: statusColor,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PhotoFallback extends StatelessWidget {
  const _PhotoFallback();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.greyLight,
      child: const Icon(Icons.apartment, color: AppColors.grey, size: 32),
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
        fontSize: 18,
        fontWeight: FontWeight.w800,
        color: AppColors.textPrimary,
      ),
    );
  }
}
