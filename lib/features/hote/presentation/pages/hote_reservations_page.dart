import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:opassage/core/theme/app_theme.dart';
import 'package:opassage/core/utils/toast_service.dart';
import 'package:opassage/features/hote/domain/models/host_models.dart';
import 'package:opassage/features/hote/presentation/providers/hote_providers.dart';

final _fcfa = NumberFormat('#,##0', 'fr_FR');
final _date = DateFormat('dd/MM/yyyy', 'fr_FR');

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

Color _statusColor(String status) => switch (status) {
      'PENDING' => AppColors.accentDark,
      'APPROVED' || 'CONFIRMED' => const Color(0xFF1B9E77),
      'CHECKED_IN' => AppColors.primary,
      'COMPLETED' => AppColors.grey,
      _ => Colors.redAccent,
    };

/// Réservations reçues par l'hôte : filtre par statut, approbation /
/// rejet (avec motif) des demandes en attente.
class HoteReservationsPage extends ConsumerStatefulWidget {
  const HoteReservationsPage({super.key});

  @override
  ConsumerState<HoteReservationsPage> createState() =>
      _HoteReservationsPageState();
}

class _HoteReservationsPageState extends ConsumerState<HoteReservationsPage> {
  String _filter = 'PENDING';
  final Set<String> _busy = {};

  Future<void> _approve(HostReservation r) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Approuver la réservation ?'),
        content: Text(
            '${r.reservationNumber} — ${r.roomName}\nClient : ${r.opasseurName}'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Approuver'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await _run(r.id, () => ref.read(hoteRepositoryProvider).approve(r.id),
        'Réservation approuvée');
  }

  Future<void> _reject(HostReservation r) async {
    final controller = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Rejeter la réservation ?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('${r.reservationNumber} — ${r.roomName}'),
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
            child: const Text('Rejeter'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await _run(
        r.id,
        () => ref
            .read(hoteRepositoryProvider)
            .reject(r.id, comment: controller.text.trim()),
        'Réservation rejetée');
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

    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Text(
              'Mes réservations',
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          SizedBox(
            height: 40,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                _FilterChip(
                  label: 'En attente',
                  selected: _filter == 'PENDING',
                  onTap: () => setState(() => _filter = 'PENDING'),
                ),
                _FilterChip(
                  label: 'À venir',
                  selected: _filter == 'UPCOMING',
                  onTap: () => setState(() => _filter = 'UPCOMING'),
                ),
                _FilterChip(
                  label: 'En cours',
                  selected: _filter == 'CHECKED_IN',
                  onTap: () => setState(() => _filter = 'CHECKED_IN'),
                ),
                _FilterChip(
                  label: 'Toutes',
                  selected: _filter == 'ALL',
                  onTap: () => setState(() => _filter = 'ALL'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          Expanded(
            child: reservations.when(
              loading: () => const Center(
                  child:
                      CircularProgressIndicator(color: AppColors.primary)),
              error: (e, _) => _ErrorRetry(
                message: e.toString().replaceFirst('Exception: ', ''),
                onRetry: () => ref.invalidate(hoteReservationsProvider),
              ),
              data: (all) {
                final items = switch (_filter) {
                  'PENDING' =>
                    all.where((r) => r.status == 'PENDING').toList(),
                  'UPCOMING' => all
                      .where((r) =>
                          r.status == 'APPROVED' || r.status == 'CONFIRMED')
                      .toList(),
                  'CHECKED_IN' =>
                    all.where((r) => r.status == 'CHECKED_IN').toList(),
                  _ => all,
                };
                if (items.isEmpty) {
                  return _Empty(filter: _filter);
                }
                return RefreshIndicator(
                  color: AppColors.primary,
                  onRefresh: () async =>
                      ref.invalidate(hoteReservationsProvider),
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    itemCount: items.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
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
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => onTap(),
        selectedColor: AppColors.primary,
        labelStyle: TextStyle(
          color: selected ? AppColors.white : AppColors.textPrimary,
          fontWeight: FontWeight.w600,
          fontSize: 13,
        ),
        backgroundColor: AppColors.white,
        showCheckmark: false,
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
    final color = _statusColor(r.status);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  r.roomName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15.5,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  _statusLabels[r.status] ?? r.status,
                  style: TextStyle(
                    color: color,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '${r.establishmentName} · ${r.reservationNumber}',
            style: const TextStyle(
                fontSize: 12.5, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(Icons.person_outline,
                  size: 16, color: AppColors.textSecondary),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  '${r.opasseurName}${r.opasseurPhone != null ? ' · ${r.opasseurPhone}' : ''}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontSize: 13, color: AppColors.textPrimary),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              const Icon(Icons.calendar_today_outlined,
                  size: 15, color: AppColors.textSecondary),
              const SizedBox(width: 5),
              Text(
                r.checkInAt != null && r.checkOutAt != null
                    ? '${_date.format(r.checkInAt!)} → ${_date.format(r.checkOutAt!)}'
                    : '—',
                style: const TextStyle(
                    fontSize: 13, color: AppColors.textPrimary),
              ),
              const Spacer(),
              Text(
                '${_fcfa.format(r.totalAmount)} FCFA',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
          if (r.isPending) ...[
            const SizedBox(height: 12),
            busy
                ? const Center(
                    child: SizedBox(
                      height: 24,
                      width: 24,
                      child: CircularProgressIndicator(
                          strokeWidth: 2.5, color: AppColors.primary),
                    ),
                  )
                : Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.redAccent,
                            side:
                                const BorderSide(color: Colors.redAccent),
                          ),
                          onPressed: onReject,
                          child: const Text('Rejeter'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton(
                          style: FilledButton.styleFrom(
                              backgroundColor: AppColors.primary),
                          onPressed: onApprove,
                          child: const Text('Approuver'),
                        ),
                      ),
                    ],
                  ),
          ],
        ],
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  final String filter;

  const _Empty({required this.filter});

  @override
  Widget build(BuildContext context) {
    final message = switch (filter) {
      'PENDING' => 'Aucune demande en attente.\nLes nouvelles réservations apparaîtront ici.',
      'UPCOMING' => 'Aucun séjour à venir.',
      'CHECKED_IN' => 'Aucun client actuellement sur place.',
      _ => 'Aucune réservation reçue pour le moment.',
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
