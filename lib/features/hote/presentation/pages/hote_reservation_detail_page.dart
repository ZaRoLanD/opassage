import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:opassage/core/router/app_router.dart';
import 'package:opassage/core/theme/app_theme.dart';
import 'package:opassage/core/utils/image_url.dart';
import 'package:opassage/core/utils/toast_service.dart';
import 'package:opassage/core/widgets/app_network_image.dart';
import 'package:opassage/features/hote/domain/models/host_models.dart';
import 'package:opassage/features/hote/presentation/providers/hote_providers.dart';
import 'package:opassage/features/hote/presentation/utils/hote_error_message.dart';
import 'package:opassage/features/hote/presentation/utils/reservation_format.dart';
import 'package:opassage/features/hote/presentation/widgets/hote_page_header.dart';
import 'package:opassage/features/hote/presentation/widgets/reject_reason_sheet.dart';

const _cardBackground = Color(0xFFFBF3DC);
const _compactLayoutBreakpoint = 380.0;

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

  Future<void> _run(
      Future<void> Function() action, String successMessage) async {
    setState(() => _busy = true);
    try {
      await action();
      if (mounted) ToastService.success(context, successMessage);
      ref.invalidate(hoteReservationsProvider);
      ref.invalidate(hoteReservationsPagerProvider);
      ref.invalidate(hoteStatsProvider);
      ref.invalidate(hoteDashboardProvider);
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
            const HotePageHeader(title: 'Détails réservation', dense: true),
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
                    ? const SizedBox(
                        height: 48,
                        child: Center(
                          child: CircularProgressIndicator(
                            color: AppColors.primary,
                          ),
                        ),
                      )
                    : LayoutBuilder(
                        builder: (context, constraints) {
                          final availableButton = FilledButton(
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: AppColors.accent,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 12,
                              ),
                            ),
                            onPressed: () => _approve(r),
                            child: const Text('Disponible'),
                          );
                          final unavailableButton = FilledButton(
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.accent,
                              foregroundColor: AppColors.primary,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 12,
                              ),
                            ),
                            onPressed: () => _reject(r),
                            child: const Text('Indisponible'),
                          );
                          if (constraints.maxWidth < 270) {
                            return Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                availableButton,
                                const SizedBox(height: 8),
                                unavailableButton,
                              ],
                            );
                          }
                          return Row(
                            children: [
                              Expanded(child: availableButton),
                              const SizedBox(width: 12),
                              Expanded(child: unavailableButton),
                            ],
                          );
                        },
                      ),
              ),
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

    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < _compactLayoutBreakpoint;
        final horizontalPadding = compact ? 12.0 : 16.0;
        return SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            horizontalPadding,
            compact ? 12 : 20,
            horizontalPadding,
            24,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(compact ? 14 : 18),
                child: AspectRatio(
                  aspectRatio: compact ? 2.2 : 16 / 10,
                  child: AppNetworkImage(
                    imageUrl: photo,
                    fallback: const _PhotoFallback(),
                  ),
                ),
              ),
              SizedBox(height: compact ? 12 : 18),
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
      },
    );
  }
}

class _InfoCard extends StatelessWidget {
  final HostReservation reservation;

  const _InfoCard({required this.reservation});

  @override
  Widget build(BuildContext context) {
    final r = reservation;
    final compact = MediaQuery.sizeOf(context).width < _compactLayoutBreakpoint;
    final location = [r.neighborhood, r.city]
        .whereType<String>()
        .where((v) => v.isNotEmpty)
        .join(', ');
    final typeLabel = establishmentTypeLabels[r.establishmentType];

    return Container(
      padding: EdgeInsets.all(compact ? 12 : 16),
      decoration: BoxDecoration(
        color: _cardBackground,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _AdaptivePair(
            leading: Text(
              r.establishmentName,
              maxLines: compact ? null : 3,
              overflow: compact ? null : TextOverflow.ellipsis,
              style: TextStyle(
                color: AppColors.primary,
                fontSize: compact ? 17 : 20,
                fontWeight: FontWeight.w800,
              ),
            ),
            trailing: location.isEmpty
                ? null
                : Text(
                    location,
                    maxLines: compact ? null : 2,
                    overflow: compact ? null : TextOverflow.ellipsis,
                    style: const TextStyle(color: AppColors.textSecondary),
                  ),
          ),
          const SizedBox(height: 6),
          _AdaptivePair(
            leading: Text(
              typeLabel ?? '—',
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
            trailing: r.unitPrice == null
                ? null
                : Text(
                    'Prix : ${fcfaFormat.format(r.unitPrice)} FCFA',
                    style: const TextStyle(color: AppColors.textSecondary),
                  ),
          ),
          Text(
            r.roomName,
            maxLines: compact ? null : 3,
            overflow: compact ? null : TextOverflow.ellipsis,
            style: const TextStyle(color: AppColors.textPrimary),
          ),
          const SizedBox(height: 18),
          LayoutBuilder(
            builder: (context, constraints) {
              final fieldWidth = constraints.maxWidth < _compactLayoutBreakpoint
                  ? constraints.maxWidth
                  : (constraints.maxWidth - 16) / 2;
              return Wrap(
                spacing: 16,
                runSpacing: 14,
                children: [
                  SizedBox(
                    width: fieldWidth,
                    child: _Field(
                      label: 'CATÉGORIE DE COMMANDE',
                      value: pricingLabels[r.pricingType] ?? '—',
                    ),
                  ),
                  SizedBox(
                    width: fieldWidth,
                    child: _Field(
                      label: 'MONTANT',
                      value: '${fcfaFormat.format(r.totalAmount)} Fr CFA',
                    ),
                  ),
                  SizedBox(
                    width: fieldWidth,
                    child: _Field(label: 'PÉRIODE', value: periodLabel(r)),
                  ),
                  SizedBox(
                    width: fieldWidth,
                    child: _Field(
                      label: 'N° RÉSERVATION',
                      value: r.reservationNumber,
                    ),
                  ),
                  SizedBox(
                    width: fieldWidth,
                    child: _Field(
                      label: 'DATE',
                      value: r.createdAt != null
                          ? longDateFormat.format(r.createdAt!)
                          : '—',
                    ),
                  ),
                  SizedBox(
                    width: fieldWidth,
                    child: _Field(
                      label: 'DATE DÉBUT DE COMMANDE',
                      value: r.checkInAt != null
                          ? compactDateFormat.format(r.checkInAt!)
                          : '—',
                    ),
                  ),
                ],
              );
            },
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

class _AdaptivePair extends StatelessWidget {
  final Widget leading;
  final Widget? trailing;

  const _AdaptivePair({required this.leading, this.trailing});

  @override
  Widget build(BuildContext context) {
    if (trailing == null) return leading;
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < _compactLayoutBreakpoint) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              leading,
              const SizedBox(height: 6),
              DefaultTextStyle.merge(
                textAlign: TextAlign.start,
                child: trailing!,
              ),
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: leading),
            const SizedBox(width: 12),
            Flexible(
              child: Align(
                alignment: Alignment.topRight,
                child: trailing,
              ),
            ),
          ],
        );
      },
    );
  }
}

class _OrderCard extends StatelessWidget {
  final HostReservation reservation;

  const _OrderCard({required this.reservation});

  @override
  Widget build(BuildContext context) {
    final r = reservation;
    final compact = MediaQuery.sizeOf(context).width < _compactLayoutBreakpoint;
    final statusTitle = r.status == 'PENDING'
        ? 'Réservation à confirmer'
        : statusLabels[r.status] ?? r.status;
    final depositLabel =
        r.paidAmount > 0 ? 'Acompte payé' : 'Acompte à payer si confirmer';
    final depositValue = r.paidAmount > 0 ? r.paidAmount : r.depositAmount;

    return Container(
      padding: EdgeInsets.all(compact ? 12 : 16),
      decoration: BoxDecoration(
        color: _cardBackground,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Détails de la commande',
            style: TextStyle(
              color: AppColors.primary,
              fontSize: compact ? 16 : 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(statusTitle,
              style: const TextStyle(
                  color: AppColors.textPrimary, fontWeight: FontWeight.w700)),
          const Divider(height: 24),
          _AdaptivePair(
            leading: const Text('Coût total commande'),
            trailing: Text(
              '${fcfaFormat.format(r.totalAmount)} FCFA',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          if (depositValue != null) ...[
            const Divider(height: 24),
            _AdaptivePair(
              leading: Text(depositLabel),
              trailing: Text(
                '${fcfaFormat.format(depositValue)} FCFA',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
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
