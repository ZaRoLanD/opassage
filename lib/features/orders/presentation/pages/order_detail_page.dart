import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:opassage/core/router/app_router.dart';
import 'package:opassage/core/theme/app_theme.dart';
import 'package:opassage/features/booking/domain/models/reservation.dart';
import 'package:opassage/features/booking/presentation/providers/booking_notifier.dart';
import 'package:opassage/features/home/presentation/widgets/home_bottom_nav_bar.dart';
import 'package:qr_flutter/qr_flutter.dart';

final reservationDetailProvider =
    FutureProvider.autoDispose.family<Reservation, String>((ref, id) {
  return ref.watch(reservationRepositoryProvider).getReservationById(id);
});

class OrderDetailPage extends ConsumerWidget {
  final String reservationId;

  const OrderDetailPage({super.key, required this.reservationId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reservation = ref.watch(reservationDetailProvider(reservationId));

    return Scaffold(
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
              data: (value) => _OrderDetailContent(reservation: value),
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
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OrderDetailContent extends StatelessWidget {
  final Reservation reservation;

  const _OrderDetailContent({required this.reservation});

  @override
  Widget build(BuildContext context) {
    final dateFormat = DateFormat('dd/MM/yyyy');
    final timeFormat = DateFormat('HH:mm');

    return CustomScrollView(
      slivers: [
        const SliverToBoxAdapter(child: SizedBox(height: 24)),
        SliverToBoxAdapter(
          child: _Header(title: 'RÃ©servation ${reservation.statusLabel}'),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: 26)),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          sliver: SliverList.list(
            children: [
              _RoomBlock(reservation: reservation),
              const SizedBox(height: 18),
              _Notice(status: reservation.status),
              const SizedBox(height: 18),
              _InfoPanel(
                items: [
                  _InfoItem('CatÃ©gorie de commande', reservation.pricingType),
                  const _InfoItem('Type de rÃ©servation', 'Classic'),
                  _InfoItem(
                    'PÃ©riode',
                    '${timeFormat.format(reservation.checkInAt)} - '
                        '${timeFormat.format(reservation.checkOutAt)}',
                  ),
                  _InfoItem('Tarif', reservation.totalLabel),
                  _InfoItem('Date', dateFormat.format(reservation.createdAt)),
                  _InfoItem(
                    'DÃ©but de commande',
                    dateFormat.format(reservation.checkInAt),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              _QrCard(reservation: reservation),
              const SizedBox(height: 24),
              const _ActionRow(),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: reservation.status == 'CONFIRMED' ? () {} : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    disabledBackgroundColor:
                        AppColors.primary.withValues(alpha: 0.35),
                    foregroundColor: AppColors.accent,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'Annuler la rÃ©servation',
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
              onPressed: () => context.go(AppRoutes.orders),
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
          'Etablissement',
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
                reservation.establishmentName ?? 'Etablissement',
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
  final String status;

  const _Notice({required this.status});

  @override
  Widget build(BuildContext context) {
    final isConfirmed = status == 'CONFIRMED';
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: isConfirmed ? const Color(0xFFE90B2F) : AppColors.primary,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Icon(
            isConfirmed ? Icons.new_releases_outlined : Icons.info_outline,
            color: AppColors.white,
            size: 34,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              isConfirmed
                  ? 'Attends le jour ou moment de ta rÃ©servation pour te rendre dans lâ€™Ã©tablissement et prÃ©senter ton QR.'
                  : 'Cette commande est actuellement au statut $status.',
              style: const TextStyle(
                color: AppColors.white,
                fontSize: 17,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoPanel extends StatelessWidget {
  final List<_InfoItem> items;

  const _InfoPanel({required this.items});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF8E7),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFF2E8C8)),
      ),
      child: Wrap(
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
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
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
            'Ã€ ton arrivÃ©e, prÃ©sente ce code QR Ã  la rÃ©ception',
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

class _ActionRow extends StatelessWidget {
  const _ActionRow();

  @override
  Widget build(BuildContext context) {
    return const Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        _RoundAction(
            icon: Icons.directions_car_outlined, label: 'Je suis en route'),
        _RoundAction(icon: Icons.call_outlined, label: 'Jâ€™appelle lâ€™hÃ´te'),
        _RoundAction(icon: Icons.navigation_outlined, label: 'Je mâ€™oriente'),
      ],
    );
  }
}

class _RoundAction extends StatelessWidget {
  final IconData icon;
  final String label;

  const _RoundAction({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 96,
      child: Column(
        children: [
          Container(
            width: 66,
            height: 66,
            decoration: const BoxDecoration(
              color: AppColors.primary,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: AppColors.accent, size: 30),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.primary,
              fontSize: 12,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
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
                child: const Text('RÃ©essayer'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
