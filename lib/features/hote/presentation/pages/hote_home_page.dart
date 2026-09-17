import 'dart:async';
import 'dart:math' as math;

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:opassage/core/api/dio_provider.dart';
import 'package:opassage/core/router/app_router.dart';
import 'package:opassage/core/theme/app_theme.dart';
import 'package:opassage/core/utils/image_url.dart';
import 'package:opassage/core/widgets/app_network_image.dart';
import 'package:opassage/features/hote/domain/models/host_models.dart';
import 'package:opassage/features/hote/presentation/providers/hote_providers.dart';
import 'package:opassage/features/hote/presentation/utils/hote_error_message.dart';
import 'package:opassage/features/notifications/presentation/providers/notification_providers.dart';
import 'package:opassage/features/security/biometric_dialog.dart';

final _fcfa = NumberFormat('#,##0', 'fr_FR');

const _green = Color(0xFF7BD8B0); // vert clair (commandes reçues)
const _grey = Color(0xFFB5B5B5); // gris (commandes acceptées)

/// Home Hôte — maquette : header violet (salutation, badge Hôte,
/// support, cloche, menu), carte wallet avec tendance mensuelle,
/// statistiques en camembert, actions rapides, carrousel
/// d'établissements, grille Outils.
class HoteHomePage extends ConsumerStatefulWidget {
  final ValueChanged<String?>? onOpenReservations;

  const HoteHomePage({
    super.key,
    this.onOpenReservations,
  });

  @override
  ConsumerState<HoteHomePage> createState() => _HoteHomePageState();
}

class _HoteHomePageState extends ConsumerState<HoteHomePage>
    with WidgetsBindingObserver {
  bool _balanceVisible = false;
  StreamSubscription<RemoteMessage>? _notificationSubscription;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _notificationSubscription = FirebaseMessaging.onMessage.listen((_) {
      _refreshUnreadNotificationCount();
    });
    // Même protection que la home opasseur : proposer l'activation
    // du déverrouillage biométrique à la première visite.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) BiometricSetupDialog.showIfNeeded(context, ref);
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_notificationSubscription?.cancel());
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.invalidate(unreadNotificationCountProvider);
    }
  }

  void _refreshUnreadNotificationCount() {
    if (!mounted) return;
    ref.invalidate(unreadNotificationCountProvider);

    // Le push peut arriver quelques millisecondes avant que le compteur soit
    // visible sur le nœud API interrogé. Une seconde lecture courte évite de
    // conserver temporairement l'ancienne valeur dans ce cas.
    unawaited(Future<void>.delayed(const Duration(seconds: 1), () {
      if (mounted) ref.invalidate(unreadNotificationCountProvider);
    }));
  }

  Future<void> _refresh() async {
    await Future.wait([
      ref.refresh(hoteDashboardProvider.future),
      ref.refresh(unreadNotificationCountProvider.future),
    ]);
  }

  void _soon(String feature) =>
      context.push(AppRoutes.comingSoon, extra: feature);

  void _openReservations() {
    final callback = widget.onOpenReservations;
    if (callback != null) {
      callback(null);
      return;
    }
    context.go(AppRoutes.hoteReservationsTab);
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(sessionManagerProvider).currentUser;
    final dashboard = ref.watch(hoteDashboardProvider);
    final dashboardData = dashboard.valueOrNull;
    final establishments = dashboardData?.establishments;

    return RefreshIndicator(
      onRefresh: _refresh,
      color: AppColors.primary,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(
            child: LegacyHoteHomeHeader(
              firstName: user?.firstName ?? 'Hôte',
              photoUrl: ImageUrl.resolve(user?.profilePhotoUrl),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                _WalletCard(
                  balance: dashboardData?.wallet,
                  error: dashboard.whenOrNull(error: (error, _) => error),
                  onRetry: () => ref.invalidate(hoteDashboardProvider),
                  visible: _balanceVisible,
                  onToggle: () =>
                      setState(() => _balanceVisible = !_balanceVisible),
                ),
                const SizedBox(height: 20),
                const _SectionTitle('Mes réalisations'),
                const SizedBox(height: 8),
                _StatsCard(
                  stats: dashboardData?.stats,
                  error: dashboard.whenOrNull(error: (error, _) => error),
                  onRetry: () => ref.invalidate(hoteDashboardProvider),
                  hostName: user?.firstName ?? '',
                  establishment: establishments?.length == 1
                      ? establishments!.first
                      : null,
                ),
                const SizedBox(height: 20),
                const _SectionTitle('Actions rapides'),
                const SizedBox(height: 8),
                _QuickActions(
                  onOpenReservations: _openReservations,
                  onSoon: _soon,
                ),
                const SizedBox(height: 20),
                _EstablishmentsCarousel(
                  establishments: establishments,
                  error: dashboard.whenOrNull(error: (error, _) => error),
                  onRetry: () => ref.invalidate(hoteDashboardProvider),
                  onManage: (establishment) => context.push(
                    AppRoutes.hoteEstablishmentDetail,
                    extra: establishment,
                  ),
                ),
                const SizedBox(height: 20),
                const _SectionTitle('Outils'),
                const SizedBox(height: 8),
                const _ToolsGrid(),
                const SizedBox(height: 8),
              ]),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Header ────────────────────────────────────────

class LegacyHoteHomeHeader extends ConsumerWidget {
  final String firstName;
  final String? photoUrl;

  const LegacyHoteHomeHeader(
      {super.key, required this.firstName, this.photoUrl});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unreadCount = ref.watch(unreadNotificationCountProvider).value ?? 0;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 8, 24),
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
            Stack(
              clipBehavior: Clip.none,
              children: [
                IconButton(
                  onPressed: () async {
                    await context.push(AppRoutes.notifications);
                    ref.invalidate(unreadNotificationCountProvider);
                  },
                  icon: const Icon(Icons.notifications_none,
                      color: AppColors.accent, size: 26),
                ),
                if (unreadCount > 0)
                  Positioned(
                    right: 4,
                    top: 4,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 5, vertical: 2),
                      constraints:
                          const BoxConstraints(minWidth: 18, minHeight: 18),
                      decoration: BoxDecoration(
                        color: AppColors.accent,
                        borderRadius: BorderRadius.circular(999),
                        border:
                            Border.all(color: AppColors.primary, width: 1.5),
                      ),
                      child: Text(
                        unreadCount > 99 ? '99+' : '$unreadCount',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontSize: 9.5,
                          height: 1,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            IconButton(
              onPressed: () => context.go(AppRoutes.hoteProfileTab),
              icon: const Icon(Icons.menu, color: AppColors.accent, size: 28),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Carte wallet ──────────────────────────────────

class _WalletCard extends StatelessWidget {
  final WalletBalance? balance;
  final Object? error;
  final VoidCallback onRetry;
  final bool visible;
  final VoidCallback onToggle;

  const _WalletCard({
    required this.balance,
    required this.error,
    required this.onRetry,
    required this.visible,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    final amount = balance?.totalBalance;
    final errorMessage = error == null ? null : hoteFriendlyError(error!);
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
          if (errorMessage != null) ...[
            _InlineError(
              message: errorMessage,
              onRetry: onRetry,
              inverted: true,
            ),
            const SizedBox(height: 10),
          ],
          Row(
            children: [
              Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: onToggle,
                  customBorder: const CircleBorder(),
                  splashColor: AppColors.accent.withValues(alpha: 0.25),
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: Icon(
                      visible ? Icons.visibility : Icons.visibility_off,
                      color: AppColors.accent,
                      size: 20,
                    ),
                  ),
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
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.white,
                    side: BorderSide(
                        color: AppColors.white.withValues(alpha: 0.6)),
                  ),
                  onPressed: () => context.go(AppRoutes.hoteWalletTab),
                  child: const Text('Voir mes transactions',
                      style: TextStyle(fontSize: 13)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ── Statistiques (camembert) ──────────────────────

class _StatsCard extends StatelessWidget {
  final HostStats? stats;
  final Object? error;
  final VoidCallback onRetry;
  final String hostName;
  final HostEstablishment? establishment;

  const _StatsCard({
    required this.stats,
    required this.error,
    required this.onRetry,
    required this.hostName,
    required this.establishment,
  });

  @override
  Widget build(BuildContext context) {
    final s = stats;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: error != null
          ? _InlineError(
              message: hoteFriendlyError(error!),
              onRetry: onRetry,
            )
          : s == null
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: CircularProgressIndicator(color: AppColors.primary),
                  ),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Statistiques $hostName',
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w800,
                        fontSize: 16.5,
                      ),
                    ),
                    if (establishment != null)
                      Text(
                        [establishment!.city, establishment!.neighborhood]
                            .whereType<String>()
                            .join(', '),
                        style: const TextStyle(
                            fontSize: 12.5, color: AppColors.textSecondary),
                      ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        SizedBox(
                          width: 110,
                          height: 110,
                          child: CustomPaint(
                            painter: _DonutPainter(segments: [
                              (s.pending.toDouble(), _green),
                              (s.approved.toDouble(), _grey),
                              (s.confirmedPaid.toDouble(), AppColors.primary),
                              (s.fulfilled.toDouble(), AppColors.accent),
                            ]),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Wrap(
                            spacing: 10,
                            runSpacing: 10,
                            children: [
                              _LegendItem(
                                value: s.pending,
                                label: 'Commandes\nreçues',
                                color: _green,
                                darkText: true,
                              ),
                              _LegendItem(
                                value: s.approved,
                                label: 'Commandes\nacceptées',
                                color: _grey,
                                darkText: true,
                              ),
                              _LegendItem(
                                value: s.confirmedPaid,
                                label: 'Réservations\nconfirmées',
                                color: AppColors.primary,
                              ),
                              _LegendItem(
                                value: s.fulfilled,
                                label: 'Réservations\nfournies',
                                color: AppColors.accent,
                                darkText: true,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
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

/// Camembert (donut) sans dépendance : un arc par segment.
class _DonutPainter extends CustomPainter {
  final List<(double, Color)> segments;

  _DonutPainter({required this.segments});

  @override
  void paint(Canvas canvas, Size size) {
    final total = segments.fold<double>(0, (acc, s) => acc + s.$1);
    final rect =
        Rect.fromLTWH(0, 0, size.width, size.height).deflate(size.width * 0.11);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.20
      ..strokeCap = StrokeCap.butt;

    if (total == 0) {
      paint.color = AppColors.greyLight;
      canvas.drawArc(rect, 0, math.pi * 2, false, paint);
      return;
    }

    var start = -math.pi / 2;
    for (final (value, color) in segments) {
      if (value <= 0) continue;
      final sweep = (value / total) * math.pi * 2;
      paint.color = color;
      // -0.03 rad d'espace entre les parts, comme la maquette
      canvas.drawArc(rect, start, math.max(sweep - 0.06, 0.02), false, paint);
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(_DonutPainter oldDelegate) =>
      oldDelegate.segments != segments;
}

class _LegendItem extends StatelessWidget {
  final int value;
  final String label;
  final Color color;
  final bool darkText;

  const _LegendItem({
    required this.value,
    required this.label,
    required this.color,
    this.darkText = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 3),
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Text(
            '$value',
            style: TextStyle(
              color: darkText ? AppColors.textPrimary : AppColors.white,
              fontWeight: FontWeight.w800,
              fontSize: 14,
            ),
          ),
        ),
        const SizedBox(height: 3),
        Text(
          label,
          textAlign: TextAlign.center,
          style: const TextStyle(
              fontSize: 10.5, color: AppColors.textSecondary, height: 1.15),
        ),
      ],
    );
  }
}

// ── Actions rapides ───────────────────────────────

class _QuickActions extends StatelessWidget {
  final VoidCallback onOpenReservations;
  final void Function(String) onSoon;

  const _QuickActions({
    required this.onOpenReservations,
    required this.onSoon,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _ActionTile(
            icon: Icons.calendar_month,
            label: 'Voir mes réservations',
            onTap: onOpenReservations,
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
            icon: Icons.card_giftcard,
            label: 'Incentives & gestion client',
            onTap: () => onSoon('Incentives & gestion client'),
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
    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        splashColor: AppColors.primary.withValues(alpha: 0.12),
        highlightColor: AppColors.primary.withValues(alpha: 0.06),
        child: Container(
          height: 94,
          padding: const EdgeInsets.all(10),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: AppColors.accentDark, size: 28, weight: 700),
              const SizedBox(height: 8),
              Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Carrousel d'établissements ────────────────────

class _EstablishmentsCarousel extends StatelessWidget {
  final List<HostEstablishment>? establishments;
  final Object? error;
  final VoidCallback onRetry;
  final ValueChanged<HostEstablishment> onManage;

  const _EstablishmentsCarousel({
    required this.establishments,
    required this.error,
    required this.onRetry,
    required this.onManage,
  });

  @override
  Widget build(BuildContext context) {
    final items = establishments;
    if (error != null) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(16),
        ),
        child: _InlineError(
          message: hoteFriendlyError(error!),
          onRetry: onRetry,
        ),
      );
    }
    if (items == null) {
      return const SizedBox(
        height: 130,
        child:
            Center(child: CircularProgressIndicator(color: AppColors.primary)),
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
            Icon(Icons.home_work_outlined, color: AppColors.grey, size: 36),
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
      height: 132,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: items.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (context, i) =>
            _EstablishmentCard(items[i], onManage: onManage),
      ),
    );
  }
}

class _EstablishmentCard extends StatelessWidget {
  final HostEstablishment establishment;
  final ValueChanged<HostEstablishment> onManage;

  const _EstablishmentCard(this.establishment, {required this.onManage});

  @override
  Widget build(BuildContext context) {
    final photo = ImageUrl.resolve(establishment.coverPhotoUrl);
    final manageLabel = _manageLabel(establishment.establishmentType);
    return Container(
      width: 320,
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      clipBehavior: Clip.antiAlias,
      child: Row(
        children: [
          SizedBox(
            width: 120,
            height: double.infinity,
            child: AppNetworkImage(
              imageUrl: photo,
              width: 120,
              fallback: const _PhotoFallback(),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(12),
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
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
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
                        fontSize: 12.5, color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: AppColors.accent,
                        padding: const EdgeInsets.symmetric(vertical: 8),
                      ),
                      onPressed: () => onManage(establishment),
                      child: Text(manageLabel,
                          style: const TextStyle(
                              fontSize: 12.5, fontWeight: FontWeight.w700)),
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

  String _manageLabel(String? type) {
    return switch (type) {
      'HOTEL' => 'Gerer cet hotel',
      'RESIDENCE_MEUBLEE' => 'Gerer cette residence',
      'APPARTEMENT' => 'Gerer cet appartement',
      'VILLA' => 'Gerer cette villa',
      _ => 'Gerer cet etablissement',
    };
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

// ── Outils ────────────────────────────────────────

class _ToolsGrid extends StatelessWidget {
  const _ToolsGrid();

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        // Colonne gauche
        Expanded(
          child: Column(
            children: [
              _ToolButton(
                icon: Icons.account_balance_wallet_outlined,
                label: 'Wallet & banque',
                onTap: () => context.go(AppRoutes.hoteWalletTab),
              ),
              const SizedBox(height: 12),
              _ToolButton(
                icon: Icons.holiday_village_outlined,
                label: 'Liste des espaces',
                onTap: () => context.push(AppRoutes.hoteRooms),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        // Acces direct a la gestion des etablissements
        Expanded(
          child: _ToolButton(
            icon: Icons.apartment_outlined,
            label: 'Mes etablissements',
            onTap: () => context.push(AppRoutes.hoteEstablishments),
          ),
        ),
        const SizedBox(width: 12),
        // Colonne droite
        Expanded(
          child: Column(
            children: [
              _ToolButton(
                icon: Icons.campaign_outlined,
                label: 'Sponsoring',
                onTap: () => context.push(AppRoutes.hoteSponsorship),
              ),
              const SizedBox(height: 12),
              _ToolButton(
                icon: Icons.add_home_outlined,
                label: 'Ajouter un espace',
                onTap: () => context.push(AppRoutes.hoteAddEstablishment),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ToolButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _ToolButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        splashColor: AppColors.primary.withValues(alpha: 0.12),
        highlightColor: AppColors.primary.withValues(alpha: 0.06),
        child: Container(
          height: 74,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: AppColors.accentDark, size: 24),
              const SizedBox(height: 6),
              Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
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
        fontSize: 18,
        fontWeight: FontWeight.w800,
        color: AppColors.textPrimary,
      ),
    );
  }
}

class _InlineError extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  final bool inverted;

  const _InlineError({
    required this.message,
    required this.onRetry,
    this.inverted = false,
  });

  @override
  Widget build(BuildContext context) {
    final textColor = inverted ? AppColors.white : AppColors.textSecondary;
    final actionColor = inverted ? AppColors.accent : AppColors.primary;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.info_outline, color: actionColor, size: 18),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                message,
                style: TextStyle(
                  color: textColor,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  height: 1.25,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: onRetry,
            style: TextButton.styleFrom(
              foregroundColor: actionColor,
              padding: EdgeInsets.zero,
              minimumSize: const Size(0, 36),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            icon: const Icon(Icons.refresh, size: 16),
            label: const Text(
              'Réessayer',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ),
      ],
    );
  }
}
