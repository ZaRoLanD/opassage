import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:opassage/core/router/app_router.dart';
import 'package:opassage/core/theme/app_theme.dart';
import 'package:opassage/core/utils/image_url.dart';
import 'package:opassage/core/utils/toast_service.dart';
import 'package:opassage/features/hote/domain/models/host_models.dart';
import 'package:opassage/features/hote/presentation/providers/hote_providers.dart';

final _fcfa = NumberFormat('#,##0', 'fr_FR');
final _date = DateFormat('d MMM', 'fr_FR');
final _time = DateFormat("HH'h'mm", 'fr_FR');

const _statusLabels = <String, String>{
  'PENDING': 'En attente',
  'APPROVED': 'Approuvée',
  'CONFIRMED': 'Confirmée',
  'CHECKED_IN': 'En cours',
  'COMPLETED': 'Terminée',
  'CANCELLED': 'Annulée',
  'REFUNDED': 'Remboursée',
  'REJECTED': 'Rejetée',
  'EXPIRED': 'Expirée',
};

const _pricingLabels = <String, String>{
  'REPOS': 'Repos / Dayuse',
  'HALF_DAY': 'Demi-journée',
  'SHORT_STAY': 'Court séjour',
  'LONG_STAY': 'Long séjour',
};

Color _statusColor(String status) => switch (status) {
      'PENDING' => AppColors.accentDark,
      'APPROVED' || 'CONFIRMED' => const Color(0xFF1B9E77),
      'CHECKED_IN' => AppColors.primary,
      'COMPLETED' => AppColors.grey,
      _ => Colors.redAccent,
    };

/// « Émis il y a X » de la maquette.
String _emittedAgo(DateTime? createdAt) {
  if (createdAt == null) return '';
  final diff = DateTime.now().difference(createdAt);
  if (diff.inMinutes < 1) return "Émis à l'instant";
  if (diff.inMinutes < 60) return 'Émis il y a ${diff.inMinutes} min';
  if (diff.inHours < 24) return 'Émis il y a ${diff.inHours} h';
  if (diff.inDays == 1) return 'Émis hier';
  return 'Émis il y a ${diff.inDays} jours';
}

/// Durée lisible : nuits pour un séjour, heures pour un repos.
String _duration(HostReservation r) {
  final start = r.checkInAt;
  final end = r.checkOutAt;
  if (start == null || end == null) return '';
  final diff = end.difference(start);
  if (diff.inHours < 24) return '(${diff.inHours} h)';
  final days = diff.inDays;
  return '($days jour${days > 1 ? 's' : ''})';
}

class HoteReservationsPage extends ConsumerStatefulWidget {
  const HoteReservationsPage({super.key});

  @override
  ConsumerState<HoteReservationsPage> createState() =>
      _HoteReservationsPageState();
}

class _HoteReservationsPageState extends ConsumerState<HoteReservationsPage> {
  String _filter = 'ALL';
  String _search = '';
  final Set<String> _busy = {};

  List<HostReservation> _apply(List<HostReservation> all) {
    var items = switch (_filter) {
      'PENDING' => all.where((r) => r.status == 'PENDING'),
      'UPCOMING' => all
          .where((r) => r.status == 'APPROVED' || r.status == 'CONFIRMED'),
      'CHECKED_IN' => all.where((r) => r.status == 'CHECKED_IN'),
      _ => all.whereType<HostReservation>(),
    };
    final q = _search.trim().toLowerCase();
    if (q.isNotEmpty) {
      items = items.where((r) =>
          r.roomName.toLowerCase().contains(q) ||
          r.establishmentName.toLowerCase().contains(q) ||
          r.opasseurName.toLowerCase().contains(q) ||
          r.reservationNumber.toLowerCase().contains(q));
    }
    return items.toList(growable: false);
  }

  Future<void> _approve(HostReservation r) async {
    final ok = await _confirmDialog(
      title: 'Confirmer la disponibilité ?',
      message:
          '${r.roomName} — ${r.reservationNumber}\nClient : ${r.opasseurName}',
      confirmLabel: 'Disponible',
      confirmColor: AppColors.primary,
    );
    if (ok != true) return;
    await _run(r.id, () => ref.read(hoteRepositoryProvider).approve(r.id),
        'Réservation approuvée — le client peut payer.');
  }

  Future<void> _reject(HostReservation r) async {
    final controller = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Espace indisponible ?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('${r.roomName} — ${r.reservationNumber}'),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Motif (visible par le client)',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Indisponible'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await _run(
        r.id,
        () => ref
            .read(hoteRepositoryProvider)
            .reject(r.id, comment: controller.text.trim()),
        'Réservation rejetée.');
  }

  Future<bool?> _confirmDialog({
    required String title,
    required String message,
    required String confirmLabel,
    required Color confirmColor,
  }) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: confirmColor),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(confirmLabel),
          ),
        ],
      ),
    );
  }

  Future<void> _run(
      String id, Future<void> Function() action, String successMessage) async {
    setState(() => _busy.add(id));
    try {
      await action();
      if (mounted) ToastService.success(context, successMessage);
      ref.invalidate(hoteReservationsProvider);
      ref.invalidate(hoteStatsProvider);
    } catch (e) {
      if (mounted) {
        ToastService.error(
            context, e.toString().replaceFirst('Exception: ', ''));
      }
    } finally {
      if (mounted) setState(() => _busy.remove(id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final reservations = ref.watch(hoteReservationsProvider);
    final all = reservations.valueOrNull ?? const <HostReservation>[];

    int countOf(String filter) => switch (filter) {
          'PENDING' => all.where((r) => r.status == 'PENDING').length,
          'UPCOMING' => all
              .where(
                  (r) => r.status == 'APPROVED' || r.status == 'CONFIRMED')
              .length,
          'CHECKED_IN' =>
            all.where((r) => r.status == 'CHECKED_IN').length,
          _ => all.length,
        };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header violet (maquette)
        Container(
          padding: const EdgeInsets.fromLTRB(8, 8, 8, 20),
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
                IconButton(
                  onPressed: () => context.go(AppRoutes.hoteHome),
                  icon: const Icon(Icons.arrow_back_ios_new,
                      color: AppColors.accent, size: 20),
                ),
                const Expanded(
                  child: Text(
                    'Mes réservations',
                    style: TextStyle(
                      color: AppColors.accent,
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => context.push(AppRoutes.notifications),
                  icon: const Icon(Icons.notifications_none,
                      color: AppColors.accent, size: 26),
                ),
              ],
            ),
          ),
        ),
        // Recherche
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
          child: TextField(
            onChanged: (v) => setState(() => _search = v),
            decoration: InputDecoration(
              hintText: 'Recherche',
              prefixIcon: const Icon(Icons.search, color: AppColors.grey),
              filled: true,
              fillColor: AppColors.white,
              contentPadding: EdgeInsets.zero,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ),
        // Onglets avec compteurs
        SizedBox(
          height: 44,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: [
              _Tab(
                label: 'Toutes',
                count: countOf('ALL'),
                selected: _filter == 'ALL',
                onTap: () => setState(() => _filter = 'ALL'),
              ),
              _Tab(
                label: 'Reçues',
                count: countOf('PENDING'),
                selected: _filter == 'PENDING',
                onTap: () => setState(() => _filter = 'PENDING'),
              ),
              _Tab(
                label: 'Confirmées',
                count: countOf('UPCOMING'),
                selected: _filter == 'UPCOMING',
                onTap: () => setState(() => _filter = 'UPCOMING'),
              ),
              _Tab(
                label: 'En cours',
                count: countOf('CHECKED_IN'),
                selected: _filter == 'CHECKED_IN',
                onTap: () => setState(() => _filter = 'CHECKED_IN'),
              ),
            ],
          ),
        ),
        Expanded(
          child: reservations.when(
            loading: () => const Center(
                child: CircularProgressIndicator(color: AppColors.primary)),
            error: (e, _) => _ErrorRetry(
              message: e.toString().replaceFirst('Exception: ', ''),
              onRetry: () => ref.invalidate(hoteReservationsProvider),
            ),
            data: (data) {
              final items = _apply(data);
              if (items.isEmpty) return _Empty(filter: _filter);
              return RefreshIndicator(
                color: AppColors.primary,
                onRefresh: () async =>
                    ref.invalidate(hoteReservationsProvider),
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
                  itemCount: items.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (context, i) => _ReservationCard(
                    reservation: items[i],
                    busy: _busy.contains(items[i].id),
                    onApprove: () => _approve(items[i]),
                    onReject: () => _reject(items[i]),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _Tab extends StatelessWidget {
  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  const _Tab({
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      splashColor: AppColors.primary.withValues(alpha: 0.1),
      child: Padding(
        padding: const EdgeInsets.only(right: 18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight:
                        selected ? FontWeight.w800 : FontWeight.w500,
                    color: selected
                        ? AppColors.primary
                        : AppColors.textSecondary,
                  ),
                ),
                const SizedBox(width: 5),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 7, vertical: 1),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '$count',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Container(
              height: 3,
              width: 40,
              decoration: BoxDecoration(
                color:
                    selected ? AppColors.primary : Colors.transparent,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ],
        ),
      ),
      ),
    );
  }
}

class _ReservationCard extends StatelessWidget {
  final HostReservation reservation;
  final bool busy;
  final VoidCallback onApprove;
  final VoidCallback onReject;

  const _ReservationCard({
    required this.reservation,
    required this.busy,
    required this.onApprove,
    required this.onReject,
  });

  @override
  Widget build(BuildContext context) {
    final r = reservation;
    final photo = ImageUrl.resolve(r.roomCoverPhotoUrl);
    final pricing = _pricingLabels[r.pricingType];
    final color = _statusColor(r.status);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox(
                  width: 110,
                  height: 96,
                  child: photo != null
                      ? Image.network(photo, fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) =>
                              const _PhotoFallback())
                      : const _PhotoFallback(),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            r.establishmentName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w800,
                              fontSize: 16,
                            ),
                          ),
                        ),
                        if (pricing != null)
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: AppColors.accent,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              pricing,
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    _Bullet(r.roomName),
                    if (r.checkInAt != null && r.checkOutAt != null)
                      _Bullet(
                        '${_date.format(r.checkInAt!)} ${_time.format(r.checkInAt!)}'
                        ' → ${_date.format(r.checkOutAt!)} ${_time.format(r.checkOutAt!)} ${_duration(r)}',
                      ),
                    _Bullet(r.opasseurName +
                        (r.opasseurPhone != null
                            ? ' · ${r.opasseurPhone}'
                            : '')),
                  ],
                ),
              ),
            ],
          ),
          const Divider(height: 20),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${_fcfa.format(r.totalAmount)} FCFA',
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Row(
                      children: [
                        const Icon(Icons.schedule,
                            size: 12, color: AppColors.textSecondary),
                        const SizedBox(width: 3),
                        Text(
                          _emittedAgo(r.createdAt),
                          style: const TextStyle(
                              fontSize: 11.5,
                              color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (r.isPending)
                busy
                    ? const SizedBox(
                        height: 26,
                        width: 26,
                        child: CircularProgressIndicator(
                            strokeWidth: 2.5, color: AppColors.primary),
                      )
                    : Row(
                        children: [
                          FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: AppColors.accent,
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12),
                            ),
                            onPressed: onApprove,
                            icon: const Icon(Icons.check, size: 16),
                            label: const Text('Disponible',
                                style: TextStyle(fontSize: 12.5)),
                          ),
                          const SizedBox(width: 8),
                          FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.accent,
                              foregroundColor: AppColors.primary,
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12),
                            ),
                            onPressed: onReject,
                            icon: const Icon(Icons.close, size: 16),
                            label: const Text('Indisponible',
                                style: TextStyle(fontSize: 12.5)),
                          ),
                        ],
                      )
              else
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    r.status == 'APPROVED'
                        ? 'En attente de paiement / confirmation'
                        : _statusLabels[r.status] ?? r.status,
                    style: TextStyle(
                      color: color,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Bullet extends StatelessWidget {
  final String text;

  const _Bullet(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('·  ',
              style: TextStyle(
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w900)),
          Expanded(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  fontSize: 12.5, color: AppColors.textPrimary),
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
      child: const Icon(Icons.bed_outlined, color: AppColors.grey, size: 32),
    );
  }
}

class _Empty extends StatelessWidget {
  final String filter;

  const _Empty({required this.filter});

  @override
  Widget build(BuildContext context) {
    final message = switch (filter) {
      'PENDING' =>
        'Aucune demande reçue.\nLes nouvelles réservations apparaîtront ici.',
      'UPCOMING' => 'Aucun séjour confirmé à venir.',
      'CHECKED_IN' => 'Aucun client actuellement sur place.',
      _ => 'Aucune réservation pour le moment.',
    };
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.event_busy_outlined,
              size: 48, color: AppColors.grey),
          const SizedBox(height: 12),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _ErrorRetry extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorRetry({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(message,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.textSecondary)),
            const SizedBox(height: 12),
            FilledButton(
              style:
                  FilledButton.styleFrom(backgroundColor: AppColors.primary),
              onPressed: onRetry,
              child: const Text('Réessayer'),
            ),
          ],
        ),
      ),
    );
  }
}
