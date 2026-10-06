import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:latlong2/latlong.dart';
import 'package:opassage/core/api/api_exception.dart';
import 'package:opassage/core/router/app_router.dart';
import 'package:opassage/core/theme/app_theme.dart';
import 'package:opassage/core/utils/toast_service.dart';
import 'package:opassage/core/widgets/confirm_dialog.dart';
import 'package:opassage/core/widgets/detail_back_handler.dart';
import 'package:opassage/core/widgets/opasseur_header_surface.dart';
import 'package:opassage/core/widgets/success_dialog.dart';
import 'package:opassage/shared/widgets/in_app_directions_page.dart';
import 'package:opassage/features/booking/domain/models/reservation.dart';
import 'package:opassage/features/booking/domain/models/reservation_payment.dart';
import 'package:opassage/features/booking/presentation/providers/booking_notifier.dart';
import 'package:opassage/features/booking/presentation/utils/reservation_period_format.dart';
import 'package:opassage/features/home/presentation/widgets/home_bottom_nav_bar.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

final reservationDetailProvider = FutureProvider.autoDispose
    .family<_OrderDetailData, String>((ref, id) async {
  final repository = ref.watch(reservationRepositoryProvider);
  final reservation = await repository.getReservationById(id);
  final payments = await repository.getReservationPayments(id);
  return _OrderDetailData(reservation: reservation, payments: payments);
});

class _OrderDetailData {
  final Reservation reservation;
  final List<ReservationPayment> payments;

  const _OrderDetailData({required this.reservation, required this.payments});
}

class OrderDetailPage extends ConsumerWidget {
  final String reservationId;

  const OrderDetailPage({super.key, required this.reservationId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reservation = ref.watch(reservationDetailProvider(reservationId));

    return DetailBackHandler(
      fallbackRoute: AppRoutes.orders,
      child: Scaffold(
        backgroundColor: const Color(0xFFF8F7FC),
        body: SafeArea(
          child: Stack(
            children: [
              reservation.when(
                loading: () => const Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                ),
                error: (_, __) => _Message(
                  icon: Icons.cloud_off_outlined,
                  title: 'Commande indisponible',
                  subtitle: 'Impossible de charger cette commande.',
                  onRetry: () => ref.invalidate(
                    reservationDetailProvider(reservationId),
                  ),
                ),
                data: (value) => _OrderDetailContent(
                  data: value,
                  onCancel: () => _cancelReservation(context, ref),
                  onCancelApproved: () =>
                      _cancelApprovedReservation(context, ref),
                  onPay: () => _goToPayment(context, ref, value.reservation),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: HomeBottomNavBar(
                  currentIndex: 1,
                  onTap: (index) {
                    if (index == 0) context.go(AppRoutes.home);
                    if (index == 1) context.go(AppRoutes.orders);
                    if (index == 2) context.go(AppRoutes.history);
                    if (index == 3) context.go(AppRoutes.favorites);
                    if (index == 4) context.go(AppRoutes.profile);
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _goToPayment(
    BuildContext context,
    WidgetRef ref,
    Reservation reservation,
  ) async {
    final displayDeadline = reservation.paymentDisplayDeadline;
    if (displayDeadline == null || !displayDeadline.isAfter(DateTime.now())) {
      ToastService.error(
        context,
        'Le délai pour commencer le paiement est écoulé.',
      );
      ref.invalidate(reservationDetailProvider(reservationId));
      return;
    }
    await context.push(AppRoutes.depositPayment, extra: reservation);
    // Au retour du flux de paiement, recharge le détail : si le
    // paiement a abouti, le statut est passé à CONFIRMED (QR dispo).
    ref.invalidate(reservationDetailProvider(reservationId));
  }

  Future<void> _cancelReservation(BuildContext context, WidgetRef ref) async {
    final confirmed = await showConfirmDialog(
      context,
      icon: Icons.event_busy_outlined,
      title: 'Veux-tu vraiment annuler\ncette réservation ?',
    );
    if (!confirmed || !context.mounted) return;

    // Choix du mode de remboursement (mockup "Dis nous ce que tu préfères")
    final refundChoice = await showDialog<String>(
      context: context,
      barrierColor: AppColors.primary,
      builder: (_) => const _RefundChoiceDialog(),
    );
    if (refundChoice == null || !context.mounted) return;

    try {
      await ref.read(reservationRepositoryProvider).refundReservation(
            reservationId: reservationId,
            refundChoice: refundChoice,
            reason: 'Annulation par le client',
          );
      if (!context.mounted) return;
      await showSuccessDialog(
        context,
        title: 'Réservation annulée',
        message: refundChoice == 'PROMO_CREDIT'
            ? 'Ton paiement est disponible en crédit O\'Passage, '
                'utilisable pour une prochaine réservation.'
            : 'La part payée par Mobile Money sera remboursée sous 72h. '
                'Les crédits promo utilisés sont restitués séparément.',
      );
      if (!context.mounted) return;
      ref.invalidate(reservationDetailProvider(reservationId));
    } catch (e) {
      if (!context.mounted) return;
      final error = _RefundErrorMessage.from(e);
      await showRefundErrorDialog(
        context,
        title: error.title,
        message: error.message,
      );
    }
  }

  Future<void> _cancelApprovedReservation(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final confirmed = await showConfirmDialog(
      context,
      icon: Icons.event_busy_outlined,
      title: 'Veux-tu vraiment annuler\ncette commande approuvée ?',
    );
    if (!confirmed || !context.mounted) return;

    unawaited(
      showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => const Center(
          child: CircularProgressIndicator(color: AppColors.accent),
        ),
      ),
    );

    try {
      await ref.read(reservationRepositoryProvider).cancelUnpaidReservation(
            reservationId: reservationId,
            reason: 'Annulation par le client avant paiement',
          );
      if (!context.mounted) return;
      Navigator.of(context, rootNavigator: true).pop();
      await showSuccessDialog(
        context,
        title: 'Commande annulée',
        message: 'La commande a été annulée. Aucun montant n’a été débité.',
      );
      if (!context.mounted) return;
      ref.invalidate(reservationDetailProvider(reservationId));
    } catch (error) {
      if (!context.mounted) return;
      Navigator.of(context, rootNavigator: true).pop();
      final message = _RefundErrorMessage.from(error);
      await showRefundErrorDialog(
        context,
        title: 'Annulation impossible',
        message: message.message,
      );
    }
  }
}

Future<void> showRefundErrorDialog(
  BuildContext context, {
  required String title,
  required String message,
}) {
  return showDialog<void>(
    context: context,
    barrierDismissible: true,
    builder: (_) => _RefundErrorDialog(title: title, message: message),
  );
}

class _RefundErrorMessage {
  final String title;
  final String message;

  const _RefundErrorMessage({required this.title, required this.message});

  factory _RefundErrorMessage.from(Object error) {
    final apiError = _extractApiException(error);
    if (apiError != null) {
      final backendMessage = _cleanBackendMessage(apiError.message);
      if (_isCancellationDeadlineExpired(backendMessage)) {
        return const _RefundErrorMessage(
          title: 'Délai d’annulation dépassé',
          message:
              'La période autorisée pour annuler cette commande est terminée. '
              'Elle reste active et ne peut plus être annulée depuis '
              'l’application. Contacte l’établissement ou le support '
              'O’Passage si tu as besoin d’aide.',
        );
      }
      if (apiError.statusCode == 409 || apiError.statusCode == 400) {
        return _RefundErrorMessage(
          title: 'Annulation impossible',
          message: backendMessage ??
              'Cette commande ne peut pas être annulée dans son état actuel. Vérifie son statut puis réessaie.',
        );
      }
      if (apiError.statusCode == 401 || apiError.statusCode == 403) {
        return const _RefundErrorMessage(
          title: 'Action non autorisée',
          message:
              'Ta session ne permet pas d’annuler cette commande. Reconnecte-toi puis réessaie.',
        );
      }
      if (apiError.statusCode == 404) {
        return const _RefundErrorMessage(
          title: 'Commande introuvable',
          message:
              'Cette commande n’est plus disponible. Actualise la page pour voir son état actuel.',
        );
      }
      if (apiError.isServerError) {
        return const _RefundErrorMessage(
          title: 'Service indisponible',
          message:
              'L’annulation n’a pas pu être finalisée pour le moment. Réessaie dans quelques instants.',
        );
      }
      return _RefundErrorMessage(
        title: 'Annulation non finalisée',
        message: backendMessage ??
            'Nous n’avons pas pu finaliser l’annulation. Réessaie dans quelques instants.',
      );
    }

    if (error is DioException) {
      switch (error.type) {
        case DioExceptionType.connectionTimeout:
        case DioExceptionType.sendTimeout:
        case DioExceptionType.receiveTimeout:
          return const _RefundErrorMessage(
            title: 'Connexion trop lente',
            message:
                'La demande d’annulation a pris trop de temps. Vérifie ta connexion puis réessaie.',
          );
        case DioExceptionType.connectionError:
        case DioExceptionType.unknown:
          return const _RefundErrorMessage(
            title: 'Connexion indisponible',
            message:
                'Impossible de joindre O’Passage pour le moment. Vérifie ta connexion internet puis réessaie.',
          );
        default:
          break;
      }
    }

    return const _RefundErrorMessage(
      title: 'Annulation non finalisée',
      message:
          'Une erreur inattendue est survenue pendant l’annulation. Réessaie dans quelques instants.',
    );
  }
}

ApiException? _extractApiException(Object error) {
  if (error is ApiException) return error;
  if (error is DioException && error.error is ApiException) {
    return error.error! as ApiException;
  }
  return null;
}

String? _cleanBackendMessage(String? message) {
  final trimmed = message?.trim();
  if (trimmed == null || trimmed.isEmpty || trimmed.toLowerCase() == 'null') {
    return null;
  }
  if (trimmed.startsWith('ApiException(') ||
      trimmed.startsWith('DioException')) {
    return null;
  }
  return trimmed;
}

bool _isCancellationDeadlineExpired(String? message) {
  if (message == null) return false;
  final normalized = message.toLowerCase();
  return normalized.contains("délai d'annulation est dépassé") ||
      normalized.contains('délai d’annulation est dépassé') ||
      normalized.contains('période autorisée pour annuler');
}

class _RefundErrorDialog extends StatelessWidget {
  final String title;
  final String message;

  const _RefundErrorDialog({required this.title, required this.message});

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(28, 32, 28, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: const BoxDecoration(
                color: Color(0xFFE90B2F),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.error_outline_rounded,
                color: Colors.white,
                size: 38,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.primary,
                fontSize: 20,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 14,
                height: 1.35,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 26),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: () => Navigator.of(context).pop(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: AppColors.accent,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  elevation: 0,
                ),
                child: const Text(
                  'Compris',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Choix du mode de remboursement (mockup) ────────

class _RefundChoiceDialog extends StatefulWidget {
  const _RefundChoiceDialog();

  @override
  State<_RefundChoiceDialog> createState() => _RefundChoiceDialogState();
}

class _RefundChoiceDialogState extends State<_RefundChoiceDialog> {
  String _choice = 'PROMO_CREDIT';

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 20),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(32),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 36, 24, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Dis nous ce que tu\npréfères stp…',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.primary,
                fontSize: 24,
                fontWeight: FontWeight.w900,
                height: 1.2,
              ),
            ),
            const SizedBox(height: 28),
            _RefundOption(
              label: 'Je désire conserver mon paiement en code promo '
                  'utilisable pour une prochaine réservation.',
              selected: _choice == 'PROMO_CREDIT',
              onTap: () => setState(() => _choice = 'PROMO_CREDIT'),
            ),
            const SizedBox(height: 16),
            _RefundOption(
              label: 'Je désire me faire rembourser mon paiement '
                  'via mon mobile money sous 72H.',
              selected: _choice == 'CASH_REFUND',
              onTap: () => setState(() => _choice = 'CASH_REFUND'),
            ),
            const SizedBox(height: 28),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: () => Navigator.of(context).pop(_choice),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: AppColors.accent,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  elevation: 0,
                ),
                child: const Text(
                  'Ok',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RefundOption extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _RefundOption({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
        decoration: BoxDecoration(
          color: const Color(0xFFFBF2D6),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 20,
              height: 20,
              margin: const EdgeInsets.only(top: 2),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: selected ? AppColors.primary : Colors.transparent,
                border: Border.all(
                  color: selected
                      ? AppColors.primary
                      : AppColors.grey.withValues(alpha: 0.5),
                  width: 2,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  height: 1.35,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OrderDetailContent extends StatelessWidget {
  final _OrderDetailData data;
  final VoidCallback onCancel;
  final VoidCallback onCancelApproved;
  final VoidCallback onPay;

  const _OrderDetailContent({
    required this.data,
    required this.onCancel,
    required this.onCancelApproved,
    required this.onPay,
  });

  void _openDirections(BuildContext context, Reservation reservation) {
    final latitude = reservation.establishmentLatitude;
    final longitude = reservation.establishmentLongitude;
    if (latitude == null || longitude == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text("Position de l'etablissement indisponible")),
      );
      return;
    }

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => InAppDirectionsPage(
          destination: LatLng(latitude, longitude),
          title: reservation.establishmentName ?? reservation.roomName,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final reservation = data.reservation;
    final payments = data.payments;
    final dateFormat = DateFormat('dd/MM/yyyy');

    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: OpasseurHeaderSurface(
            topSpacing: 24,
            bottomSpacing: 26,
            child: _Header(title: 'Réservation ${reservation.statusLabel}'),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          sliver: SliverList.list(
            children: [
              _RoomBlock(reservation: reservation),
              const SizedBox(height: 18),
              _Notice(reservation: reservation),
              const SizedBox(height: 18),
              _InfoPanel(
                title: 'Résumé de la commande',
                icon: Icons.receipt_long_outlined,
                items: [
                  _InfoItem(
                      'Catégorie de commande', _categoryLabel(reservation)),
                  const _InfoItem('Type de réservation', 'Classic'),
                  _InfoItem(
                    'Arrivée',
                    reservationDateTimeLabel(reservation.checkInAt),
                  ),
                  _InfoItem(
                    'Départ',
                    reservationDateTimeLabel(reservation.checkOutAt),
                  ),
                  _InfoItem(
                    'Durée',
                    reservationDurationLabel(reservation),
                  ),
                  _InfoItem('Tarif total', reservation.totalLabel),
                  _InfoItem('Date d’émission',
                      dateFormat.format(reservation.createdAt)),
                  _InfoItem('N° commande', reservation.reservationNumber),
                  _InfoItem('Statut commande', reservation.statusLabel),
                ],
              ),
              if (reservation.status == 'COMPLETED' ||
                  reservation.status == 'CONFIRMED' ||
                  reservation.paidAt != null) ...[
                const SizedBox(height: 18),
                _PaymentPanel(reservation: reservation, payments: payments),
              ],
              const SizedBox(height: 22),
              _QrCard(reservation: reservation),
              const SizedBox(height: 24),
              _ActionRow(
                reservation: reservation,
                onOrient: () => _openDirections(context, reservation),
              ),
              const SizedBox(height: 24),
              if (reservation.status == 'APPROVED') ...[
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: onPay,
                    icon: const Icon(Icons.payment_outlined),
                    label: const Text('Procéder au paiement'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: AppColors.accent,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      textStyle: const TextStyle(
                        fontWeight: FontWeight.w900,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: onCancelApproved,
                    icon: const Icon(Icons.close),
                    label: const Text('Annuler la commande'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFE90B2F),
                      foregroundColor: AppColors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      textStyle: const TextStyle(
                        fontWeight: FontWeight.w900,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ),
              ] else
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: reservation.canRequestRefund ? onCancel : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      disabledBackgroundColor:
                          AppColors.primary.withValues(alpha: 0.35),
                      foregroundColor: AppColors.accent,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: const Text(
                      'Annuler la réservation',
                      style: TextStyle(fontWeight: FontWeight.w900),
                    ),
                  ),
                ),
              const SizedBox(height: 132),
            ],
          ),
        ),
      ],
    );
  }
}

class _Header extends StatelessWidget {
  final String title;

  const _Header({required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Row(
        children: [
          SizedBox(
            width: 48,
            height: 48,
            child: OutlinedButton(
              onPressed: () => context.goBack(AppRoutes.orders),
              style: OutlinedButton.styleFrom(
                padding: EdgeInsets.zero,
                side: const BorderSide(color: AppColors.primary, width: 2),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15),
                ),
              ),
              child: const Icon(
                Icons.arrow_back_ios_new,
                color: AppColors.primary,
                size: 21,
              ),
            ),
          ),
          const SizedBox(width: 18),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                color: AppColors.primary,
                fontSize: 28,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RoomBlock extends StatelessWidget {
  final Reservation reservation;

  const _RoomBlock({required this.reservation});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          height: 210,
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Center(
            child:
                Icon(Icons.hotel_outlined, color: AppColors.primary, size: 56),
          ),
        ),
        const SizedBox(height: 18),
        const Text(
          'établissement',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 22,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: Text(
                reservation.establishmentName ?? 'établissement',
                style: const TextStyle(
                  color: AppColors.primary,
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Text(
              reservation.establishmentCity ?? '',
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _Notice extends StatelessWidget {
  final Reservation reservation;

  const _Notice({required this.reservation});

  @override
  Widget build(BuildContext context) {
    final notice = _StatusNotice.fromStatus(reservation.status);
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: notice.backgroundColor,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Stack(
        children: [
          Padding(
            padding: EdgeInsets.only(
              bottom: reservation.status == 'APPROVED' ? 22 : 0,
            ),
            child: Row(
              children: [
                Icon(notice.icon, color: AppColors.white, size: 34),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    notice.message,
                    style: const TextStyle(
                      color: AppColors.white,
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (reservation.status == 'APPROVED')
            Positioned(
              right: 0,
              bottom: 0,
              child: _PaymentCountdown(
                deadline: reservation.paymentDisplayDeadline,
              ),
            ),
        ],
      ),
    );
  }
}

class _StatusNotice {
  final IconData icon;
  final String message;
  final Color backgroundColor;

  const _StatusNotice({
    required this.icon,
    required this.message,
    required this.backgroundColor,
  });

  factory _StatusNotice.fromStatus(String status) {
    switch (status) {
      case 'PENDING':
        return const _StatusNotice(
          icon: Icons.schedule_outlined,
          message: 'Ta commande est en attente de validation par l’hôte.',
          backgroundColor: AppColors.primary,
        );
      case 'APPROVED':
        return const _StatusNotice(
          icon: Icons.payments_outlined,
          message:
              'Ta commande est acceptée. Paie l’acompte pour la confirmer.',
          backgroundColor: Color(0xFFE90B2F),
        );
      case 'CONFIRMED':
        return const _StatusNotice(
          icon: Icons.new_releases_outlined,
          message:
              'Attends le jour ou le moment de ta réservation pour te rendre dans l’établissement et présenter ton QR.',
          backgroundColor: Color(0xFFE90B2F),
        );
      case 'CHECKED_IN':
        return const _StatusNotice(
          icon: Icons.login_outlined,
          message: 'Ton séjour a commencé. Profite de ta réservation.',
          backgroundColor: AppColors.primary,
        );
      case 'COMPLETED':
        return const _StatusNotice(
          icon: Icons.done_all,
          message:
              'Cette commande est terminée. Les informations de paiement restent disponibles.',
          backgroundColor: AppColors.primary,
        );
      case 'CANCELLED':
        return const _StatusNotice(
          icon: Icons.cancel_outlined,
          message: 'Cette commande a été annulée.',
          backgroundColor: Color(0xFFE90B2F),
        );
      case 'REFUNDED':
        return const _StatusNotice(
          icon: Icons.replay_circle_filled_outlined,
          message: 'Cette commande a été remboursée.',
          backgroundColor: Color(0xFF185B8F),
        );
      case 'REJECTED':
        return const _StatusNotice(
          icon: Icons.close,
          message: 'Cette commande a été refusée par l’hôte.',
          backgroundColor: Color(0xFFE90B2F),
        );
      case 'EXPIRED':
        return const _StatusNotice(
          icon: Icons.timer_off_outlined,
          message:
              'Cette commande a expiré car l’acompte n’a pas été payé à temps.',
          backgroundColor: Color(0xFFE90B2F),
        );
      default:
        return const _StatusNotice(
          icon: Icons.info_outline,
          message: 'Cette commande est en cours de traitement.',
          backgroundColor: AppColors.primary,
        );
    }
  }
}

class _PaymentCountdown extends StatefulWidget {
  final DateTime? deadline;

  const _PaymentCountdown({required this.deadline});

  @override
  State<_PaymentCountdown> createState() => _PaymentCountdownState();
}

class _PaymentCountdownState extends State<_PaymentCountdown> {
  Timer? _timer;
  late DateTime _deadline;
  late int _remainingSeconds;

  @override
  void initState() {
    super.initState();
    _resetDeadline();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  @override
  void didUpdateWidget(covariant _PaymentCountdown oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.deadline != widget.deadline) {
      _resetDeadline();
    }
  }

  void _resetDeadline() {
    _deadline = widget.deadline ?? DateTime.now();
    _remainingSeconds = _secondsUntilDeadline();
  }

  void _tick() {
    final bounded = _secondsUntilDeadline();
    if (bounded == _remainingSeconds || !mounted) return;
    setState(() => _remainingSeconds = bounded);
    if (bounded == 0) {
      _timer?.cancel();
    }
  }

  int _secondsUntilDeadline() {
    final seconds = _deadline.difference(DateTime.now()).inSeconds + 1;
    return seconds.clamp(0, 180).toInt();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final minutes = _remainingSeconds ~/ 60;
    final seconds = (_remainingSeconds % 60).toString().padLeft(2, '0');
    return Text(
      '$minutes:$seconds',
      style: const TextStyle(
        color: AppColors.white,
        fontSize: 16,
        fontWeight: FontWeight.w900,
      ),
    );
  }
}

class _InfoPanel extends StatelessWidget {
  final String title;
  final IconData icon;
  final List<_InfoItem> items;

  const _InfoPanel({
    required this.title,
    required this.icon,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF8E7),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFF2E8C8)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: AppColors.primary, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Wrap(
            runSpacing: 16,
            spacing: 16,
            children: items.map((item) {
              return SizedBox(
                width: MediaQuery.of(context).size.width / 2 - 48,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.label.toUpperCase(),
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      item.value,
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

class _PaymentPanel extends StatelessWidget {
  final Reservation reservation;
  final List<ReservationPayment> payments;

  const _PaymentPanel({required this.reservation, required this.payments});

  @override
  Widget build(BuildContext context) {
    final payment = _selectedPayment;
    final paidAt = payment?.paidAt ?? reservation.paidAt;
    final paidAtLabel =
        paidAt != null ? DateFormat('dd/MM/yyyy HH:mm').format(paidAt) : '—';
    final providerLabel = payment?.providerLabel ??
        reservation.paymentProviderLabel ??
        'Non renseigné';
    final paymentReference = payment?.paymentReference.isNotEmpty == true
        ? payment!.paymentReference
        : reservation.paymentReference ?? '—';

    return _InfoPanel(
      title: 'Paiement de l’acompte',
      icon: Icons.verified_outlined,
      items: [
        _InfoItem('Acompte payé',
            payment?.amountLabel ?? reservation.confirmedDepositLabel),
        _InfoItem('Moyen de paiement', providerLabel),
        _InfoItem('Date de paiement', paidAtLabel),
        _InfoItem('Référence paiement', paymentReference),
      ],
    );
  }

  ReservationPayment? get _selectedPayment {
    final successfulDeposits = payments.where(
      (payment) =>
          payment.paymentType == 'DEPOSIT' && payment.status == 'SUCCESS',
    );
    if (successfulDeposits.isNotEmpty) return successfulDeposits.last;

    final deposits =
        payments.where((payment) => payment.paymentType == 'DEPOSIT');
    if (deposits.isNotEmpty) return deposits.last;

    return payments.isNotEmpty ? payments.last : null;
  }
}

class _InfoItem {
  final String label;
  final String value;

  const _InfoItem(this.label, this.value);
}

class _QrCard extends StatelessWidget {
  final Reservation reservation;

  const _QrCard({required this.reservation});

  @override
  Widget build(BuildContext context) {
    if (!reservation.hasActiveQrCode) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: const Color(0xFFE7E2EC)),
        ),
        child: const Column(
          children: [
            Icon(Icons.qr_code_2_outlined, color: AppColors.primary, size: 48),
            SizedBox(height: 10),
            Text(
              'QR code indisponible pour ce statut',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.primary,
                fontSize: 15,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(22, 22, 22, 20),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: [
          QrImageView(
            data: reservation.qrCodeToken!,
            version: QrVersions.auto,
            size: 210,
            backgroundColor: AppColors.primary,
            eyeStyle: const QrEyeStyle(
              eyeShape: QrEyeShape.square,
              color: AppColors.accent,
            ),
            dataModuleStyle: const QrDataModuleStyle(
              dataModuleShape: QrDataModuleShape.square,
              color: AppColors.accent,
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'à ton arrivée, présente ce code QR à la réception',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.accent,
              fontSize: 14,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionRow extends ConsumerStatefulWidget {
  final Reservation reservation;
  final VoidCallback onOrient;

  const _ActionRow({
    required this.reservation,
    required this.onOrient,
  });

  @override
  ConsumerState<_ActionRow> createState() => _ActionRowState();
}

class _ActionRowState extends ConsumerState<_ActionRow> {
  bool _notifyingHost = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.reservation.status == 'CONFIRMED';

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        _RoundAction(
          icon: Icons.directions_car_outlined,
          label: 'Je suis en route',
          enabled: enabled,
          loading: _notifyingHost,
          onTap: _notifyHost,
        ),
        _RoundAction(
          icon: Icons.call_outlined,
          label: "J'appelle l'hôte",
          enabled: enabled,
          onTap: _callHost,
        ),
        _RoundAction(
          icon: Icons.navigation_outlined,
          label: "Je m'oriente",
          enabled: enabled,
          onTap: widget.onOrient,
        ),
      ],
    );
  }

  Future<void> _notifyHost() async {
    if (_notifyingHost) return;
    setState(() => _notifyingHost = true);
    try {
      await ref
          .read(reservationRepositoryProvider)
          .notifyHostOnTheWay(widget.reservation.id);
      if (!mounted) return;
      ToastService.success(context, "L'hote a ete prevenu.");
    } catch (error) {
      if (!mounted) return;
      ToastService.error(context, bookingErrorMessage(error));
    } finally {
      if (mounted) setState(() => _notifyingHost = false);
    }
  }

  Future<void> _callHost() async {
    final phone = widget.reservation.hostPhoneNumber?.trim();
    if (phone == null || phone.isEmpty) {
      ToastService.error(
        context,
        "Le numero de l'hote n'est pas disponible.",
      );
      return;
    }

    final normalized = phone.replaceAll(RegExp(r'[^\d+]'), '');
    if (normalized.isEmpty) {
      ToastService.error(context, "Le numero de l'hote n'est pas valide.");
      return;
    }

    try {
      final launched = await launchUrl(
        Uri(scheme: 'tel', path: normalized),
        mode: LaunchMode.externalApplication,
      );
      if (!mounted || launched) return;
      ToastService.error(
        context,
        "Impossible d'ouvrir l'application telephone.",
      );
    } catch (_) {
      if (!mounted) return;
      ToastService.error(
        context,
        "Impossible d'ouvrir l'application telephone.",
      );
    }
  }
}

class _RoundAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool enabled;
  final VoidCallback? onTap;
  final bool loading;

  const _RoundAction({
    required this.icon,
    required this.label,
    required this.enabled,
    this.onTap,
    this.loading = false,
  });

  @override
  Widget build(BuildContext context) {
    final background = enabled ? AppColors.primary : const Color(0xFFE1DFE7);
    final foreground = enabled ? AppColors.accent : const Color(0xFF8E8A92);
    final textColor = enabled ? AppColors.primary : const Color(0xFF8E8A92);

    return SizedBox(
      width: 96,
      child: Opacity(
        opacity: enabled ? 1 : 0.72,
        child: GestureDetector(
          onTap: enabled && !loading ? onTap : null,
          child: Column(
            children: [
              Container(
                width: 66,
                height: 66,
                decoration: BoxDecoration(
                  color: background,
                  shape: BoxShape.circle,
                ),
                child: loading
                    ? const Padding(
                        padding: EdgeInsets.all(21),
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: AppColors.accent,
                        ),
                      )
                    : Icon(icon, color: foreground, size: 30),
              ),
              const SizedBox(height: 8),
              Text(
                label,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: textColor,
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String _categoryLabel(Reservation reservation) {
  switch (reservation.pricingType) {
    case 'REPOS':
      return 'Dayuse/Repos';
    case 'HALF_DAY':
      return 'Demi-journée';
    case 'SHORT_STAY':
      return 'Court séjour';
    case 'LONG_STAY':
      return 'Long séjour';
    default:
      return reservation.pricingType;
  }
}

class _Message extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onRetry;

  const _Message({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: AppColors.primary, size: 46),
            const SizedBox(height: 16),
            Text(
              title,
              style: const TextStyle(
                color: AppColors.primary,
                fontSize: 20,
                fontWeight: FontWeight.w900,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              subtitle,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
              textAlign: TextAlign.center,
            ),
            if (onRetry != null) ...[
              const SizedBox(height: 18),
              OutlinedButton(
                onPressed: onRetry,
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  side: const BorderSide(color: AppColors.primary),
                ),
                child: const Text('Réessayer'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
