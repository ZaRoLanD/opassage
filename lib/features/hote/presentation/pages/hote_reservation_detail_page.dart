import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:opassage/core/router/app_router.dart';
import 'package:opassage/core/theme/app_theme.dart';
import 'package:opassage/core/utils/image_url.dart';
import 'package:opassage/core/utils/toast_service.dart';
import 'package:opassage/features/hote/domain/models/host_models.dart';
import 'package:opassage/features/hote/presentation/providers/hote_providers.dart';
import 'package:opassage/features/hote/presentation/utils/hote_error_message.dart';
import 'package:opassage/features/hote/presentation/utils/reservation_format.dart';
import 'package:opassage/features/hote/presentation/widgets/reject_reason_sheet.dart';

const _cardBackground = Color(0xFFFBF3DC);

class HoteReservationDetailPage extends ConsumerStatefulWidget {
  final HostReservation? reservation;

  const HoteReservationDetailPage({super.key, required this.reservation});

  @override
  ConsumerState<HoteReservationDetailPage> createState() =>
      _HoteReservationDetailPageState();
}

class _HoteReservationDetailPageState
    extends ConsumerState<HoteReservationDetailPage> {
  bool _busy = false;

  Future<void> _approve(HostReservation r) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Confirmer la disponibilité ?'),
        content: Text(
          '${r.roomName} — ${r.reservationNumber}\nClient : ${r.opasseurName}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Disponible'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await _run(() => ref.read(hoteRepositoryProvider).approve(r.id),
        'Réservation approuvée — le client peut payer.');
  }

  Future<void> _reject(HostReservation r) async {
    final comment = await showRejectReasonSheet(context);
    if (comment == null) return;
    await _run(
        () => ref.read(hoteRepositoryProvider).reject(r.id, comment: comment),
        'Réservation rejetée.');
  }

  Future<void> _run(Future<void> Function() action, String successMessage) async {
    setState(() => _busy = true);
    try {
      await action();
      if (mounted) ToastService.success(context, successMessage);
      ref.invalidate(hoteReservationsProvider);
      ref.invalidate(hoteStatsProvider);
      if (mounted) context.goBack(AppRoutes.hoteHome);
    } catch (e) {
      if (mounted) {
        ToastService.error(
            context, hoteFriendlyError(e, fallback: 'Action impossible'));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.reservation;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            const _Header(),
            if (r == null)
              const Expanded(child: _NotFound())
            else
              Expanded(child: _Body(reservation: r)),
          ],
        ),
      ),
      bottomNavigationBar: r == null || !r.isPending
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: _busy
                    ? const Center(
                        child: Padding(
                          padding: EdgeInsets.all(12),
                          child: CircularProgressIndicator(
                              color: AppColors.primary),
                        ),
                      )
                    : Row(
                        children: [
                          Expanded(
                            child: FilledButton(
                              style: FilledButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                foregroundColor: AppColors.accent,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 14),
                              ),
                              onPressed: () => _approve(r),
                              child: const Text('Disponible'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: FilledButton(
                              style: FilledButton.styleFrom(
                                backgroundColor: AppColors.accent,
                                foregroundColor: AppColors.primary,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 14),
                              ),
                              onPressed: () => _reject(r),
                              child: const Text('Indisponible'),
                            ),
                          ),
                        ],
                      ),
              ),
            ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 8, 16, 20),
      decoration: const BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(28),
          bottomRight: Radius.circular(28),
        ),
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: () => context.goBack(AppRoutes.hoteHome),
            icon: const Icon(Icons.arrow_back_ios_new,
                color: AppColors.accent, size: 20),
          ),
          const Text(
            'Détails réservation',
            style: TextStyle(
              color: AppColors.accent,
              fontSize: 22,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _NotFound extends StatelessWidget {
  const _NotFound();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 48, color: AppColors.grey),
            const SizedBox(height: 12),
            const Text(
              'Réservation introuvable.',
              style: TextStyle(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 16),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
              onPressed: () => context.goBack(AppRoutes.hoteHome),
              child: const Text('Retour'),
            ),
          ],
        ),
      ),
    );
  }
}

class _Body extends StatelessWidget {
  final HostReservation reservation;

  const _Body({required this.reservation});

  @override
  Widget build(BuildContext context) {
    final r = reservation;
    final photo = ImageUrl.resolve(r.roomCoverPhotoUrl);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: AspectRatio(
              aspectRatio: 16 / 10,
              child: photo != null
                  ? Image.network(photo, fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const _PhotoFallback())
                  : const _PhotoFallback(),
            ),
          ),
          const SizedBox(height: 18),
          _InfoCard(reservation: r),
          const SizedBox(height: 16),
          _OrderCard(reservation: r),
          if (r.isPending) ...[
            const SizedBox(height: 16),
            const _PendingBanner(),
          ],
        ],
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  final HostReservation reservation;

  const _InfoCard({required this.reservation});

  @override
  Widget build(BuildContext context) {
    final r = reservation;
    final location = [r.neighborhood, r.city]
        .whereType<String>()
        .where((v) => v.isNotEmpty)
        .join(', ');
    final typeLabel = establishmentTypeLabels[r.establishmentType];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _cardBackground,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  r.establishmentName,
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              if (location.isNotEmpty)
                Text(location,
                    style: const TextStyle(color: AppColors.textSecondary)),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  typeLabel ?? '—',
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (r.unitPrice != null)
                Text(
                  'Prix : ${fcfaFormat.format(r.unitPrice)} FCFA',
                  style: const TextStyle(color: AppColors.textSecondary),
                ),
            ],
          ),
          Text(r.roomName, style: const TextStyle(color: AppColors.textPrimary)),
          const SizedBox(height: 18),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _Field(label: 'CATÉGORIE DE COMMANDE',
                        value: pricingLabels[r.pricingType] ?? '—'),
                    const SizedBox(height: 14),
                    _Field(label: 'PÉRIODE', value: periodLabel(r)),
                    const SizedBox(height: 14),
                    _Field(
                      label: 'DATE',
                      value: r.createdAt != null
                          ? longDateFormat.format(r.createdAt!)
                          : '—',
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _Field(
                      label: 'MONTANT',
                      value: '${fcfaFormat.format(r.totalAmount)} Fr CFA',
                    ),
                    const SizedBox(height: 14),
                    _Field(label: 'N° RÉSERVATION', value: r.reservationNumber),
                    const SizedBox(height: 14),
                    _Field(
                      label: 'DATE DÉBUT DE COMMANDE',
                      value: r.checkInAt != null
                          ? compactDateFormat.format(r.checkInAt!)
                          : '—',
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Field extends StatelessWidget {
  final String label;
  final String value;

  const _Field({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            color: AppColors.primary,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _OrderCard extends StatelessWidget {
  final HostReservation reservation;

  const _OrderCard({required this.reservation});

  @override
  Widget build(BuildContext context) {
    final r = reservation;
    final statusTitle = r.status == 'PENDING'
        ? 'Réservation à confirmer'
        : statusLabels[r.status] ?? r.status;
    final depositLabel =
        r.paidAmount > 0 ? 'Acompte payé' : 'Acompte à payer si confirmer';
    final depositValue = r.paidAmount > 0 ? r.paidAmount : r.depositAmount;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _cardBackground,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Détails de la commande',
            style: TextStyle(
              color: AppColors.primary,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(statusTitle,
              style: const TextStyle(
                  color: AppColors.textPrimary, fontWeight: FontWeight.w700)),
          const Divider(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Coût total commande'),
              Text('${fcfaFormat.format(r.totalAmount)} FCFA',
                  style: const TextStyle(fontWeight: FontWeight.w700)),
            ],
          ),
          if (depositValue != null) ...[
            const Divider(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(depositLabel),
                Text('${fcfaFormat.format(depositValue)} FCFA',
                    style: const TextStyle(fontWeight: FontWeight.w700)),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _PendingBanner extends StatelessWidget {
  const _PendingBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFE90B2F),
        borderRadius: BorderRadius.circular(14),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info, color: AppColors.white),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              "Cet O'Passeur désire être hébergé par toi ! Nous te prions "
              "de lui accorder ce privilège s'il te plaît.",
              style: TextStyle(
                color: AppColors.white,
                fontWeight: FontWeight.w700,
                height: 1.3,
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
      child: const Icon(Icons.bed_outlined, color: AppColors.grey, size: 40),
    );
  }
}
