import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:opassage/core/router/app_router.dart';
import 'package:opassage/core/theme/app_theme.dart';
import 'package:opassage/core/widgets/detail_back_handler.dart';
import 'package:opassage/core/widgets/opasseur_header_surface.dart';
import 'package:opassage/features/booking/domain/models/reservation_history_entry.dart';
import 'package:opassage/features/booking/presentation/providers/booking_notifier.dart';
import 'package:opassage/features/home/presentation/widgets/home_bottom_nav_bar.dart';

final reservationHistoryProvider = FutureProvider.autoDispose
    .family<List<ReservationHistoryEntry>, String>((ref, reservationId) {
  return ref
      .watch(reservationRepositoryProvider)
      .getReservationHistory(reservationId);
});

class HistoryDetailPage extends ConsumerWidget {
  final String reservationId;

  const HistoryDetailPage({super.key, required this.reservationId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final history = ref.watch(reservationHistoryProvider(reservationId));
    final compact = MediaQuery.sizeOf(context).width <= 360;

    return DetailBackHandler(
      fallbackRoute: AppRoutes.history,
      child: Scaffold(
        backgroundColor: const Color(0xFFF8F7FC),
        body: SafeArea(
          child: Stack(
            children: [
              CustomScrollView(
                slivers: [
                  SliverToBoxAdapter(
                    child: OpasseurHeaderSurface(
                      topSpacing: 26,
                      bottomSpacing: 28,
                      child: _Header(reservationId: reservationId),
                    ),
                  ),
                  history.when(
                    loading: () => const SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.only(top: 90),
                        child: Center(
                          child: CircularProgressIndicator(
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ),
                    error: (_, __) => SliverToBoxAdapter(
                      child: _StateMessage(
                        icon: Icons.cloud_off_outlined,
                        title: 'Timeline indisponible',
                        subtitle:
                            'Impossible de charger les événements de cette réservation.',
                        onRetry: () => ref.invalidate(
                          reservationHistoryProvider(reservationId),
                        ),
                      ),
                    ),
                    data: (entries) {
                      if (entries.isEmpty) {
                        return const SliverToBoxAdapter(
                          child: _StateMessage(
                            icon: Icons.timeline_outlined,
                            title: 'Aucun événement',
                            subtitle:
                                'Les changements de statut apparaîtront ici.',
                          ),
                        );
                      }

                      return SliverPadding(
                        padding: EdgeInsets.fromLTRB(
                          compact ? 16 : 30,
                          0,
                          compact ? 16 : 30,
                          150,
                        ),
                        sliver: SliverList.separated(
                          itemCount: entries.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 0),
                          itemBuilder: (context, index) => _TimelineEntryCard(
                            entry: entries[index],
                            isFirst: index == 0,
                            isLast: index == entries.length - 1,
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: HomeBottomNavBar(
                  currentIndex: 2,
                  onTap: (index) => _handleBottomNavTap(context, index),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _handleBottomNavTap(BuildContext context, int index) {
    if (index == 0) {
      context.go(AppRoutes.home);
      return;
    }
    if (index == 1) {
      context.go(AppRoutes.orders);
      return;
    }
    if (index == 2) {
      context.go(AppRoutes.history);
      return;
    }
    if (index == 3) {
      context.go(AppRoutes.favorites);
      return;
    }
    if (index == 4) {
      context.go(AppRoutes.profile);
      return;
    }
  }
}

class _Header extends StatelessWidget {
  final String reservationId;

  const _Header({required this.reservationId});

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width <= 360;
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: compact ? 16 : 26),
      child: Row(
        children: [
          SizedBox(
            width: compact ? 48 : 56,
            height: compact ? 48 : 56,
            child: OutlinedButton(
              onPressed: () => context.goBack(AppRoutes.history),
              style: OutlinedButton.styleFrom(
                padding: EdgeInsets.zero,
                side: const BorderSide(color: AppColors.primary, width: 2),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
              ),
              child: const Icon(
                Icons.chevron_left,
                size: 34,
                color: AppColors.primary,
              ),
            ),
          ),
          SizedBox(width: compact ? 16 : 28),
          Expanded(
            child: Text(
              'Timeline',
              style: TextStyle(
                color: AppColors.primary,
                fontSize: compact ? 22 : 25,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TimelineEntryCard extends StatelessWidget {
  final ReservationHistoryEntry entry;
  final bool isFirst;
  final bool isLast;

  const _TimelineEntryCard({
    required this.entry,
    required this.isFirst,
    required this.isLast,
  });

  @override
  Widget build(BuildContext context) {
    final color = _statusColor(entry.newStatus);
    final compact = MediaQuery.sizeOf(context).width <= 360;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: compact ? 30 : 34,
            child: Column(
              children: [
                Expanded(
                  child: Container(
                    width: 3,
                    color: isFirst ? Colors.transparent : AppColors.primary,
                  ),
                ),
                Container(
                  width: compact ? 30 : 34,
                  height: compact ? 30 : 34,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    _statusIcon(entry.newStatus),
                    color: AppColors.white,
                    size: compact ? 18 : 20,
                  ),
                ),
                Expanded(
                  child: Container(
                    width: 3,
                    color: isLast ? Colors.transparent : AppColors.primary,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: compact ? 10 : 14),
          Expanded(
            child: Container(
              margin: const EdgeInsets.symmetric(vertical: 10),
              padding: EdgeInsets.all(compact ? 14 : 18),
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFE5E1EA)),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.08),
                    blurRadius: 12,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    entry.transitionLabel,
                    style: TextStyle(
                      color: AppColors.primary,
                      fontSize: compact ? 16 : 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 10),
                  _MetaLine(
                    icon: Icons.event_outlined,
                    text: DateFormat('dd/MM/yyyy HH:mm').format(
                      entry.createdAt,
                    ),
                  ),
                  if (entry.changedBy != null &&
                      entry.changedBy!.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    _MetaLine(
                      icon: Icons.person_outline,
                      text: 'Acteur: ${_shortId(entry.changedBy!)}',
                    ),
                  ],
                  if (entry.comment != null && entry.comment!.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Text(
                      entry.comment!,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 14,
                        height: 1.35,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'COMPLETED':
      case 'CONFIRMED':
      case 'CHECKED_IN':
        return AppColors.primary;
      case 'APPROVED':
        return const Color(0xFF47712D);
      case 'CANCELLED':
      case 'REJECTED':
      case 'EXPIRED':
        return const Color(0xFFE90B2F);
      case 'REFUNDED':
        return const Color(0xFF0B76E9);
      default:
        return const Color(0xFF8E8A92);
    }
  }

  IconData _statusIcon(String status) {
    switch (status) {
      case 'PENDING':
        return Icons.schedule;
      case 'APPROVED':
        return Icons.check_circle_outline;
      case 'CONFIRMED':
        return Icons.qr_code_2;
      case 'CHECKED_IN':
        return Icons.login;
      case 'COMPLETED':
        return Icons.done_all;
      case 'CANCELLED':
      case 'REJECTED':
      case 'EXPIRED':
        return Icons.close;
      case 'REFUNDED':
        return Icons.replay;
      default:
        return Icons.info_outline;
    }
  }
}

class _MetaLine extends StatelessWidget {
  final IconData icon;
  final String text;

  const _MetaLine({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: AppColors.primary, size: 18),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

class _StateMessage extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onRetry;

  const _StateMessage({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(30, 90, 30, 0),
      child: Column(
        children: [
          Icon(icon, color: AppColors.primary, size: 56),
          const SizedBox(height: 18),
          Text(
            title,
            style: const TextStyle(
              color: AppColors.primary,
              fontSize: 22,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.textSecondary),
          ),
          if (onRetry != null) ...[
            const SizedBox(height: 18),
            TextButton(onPressed: onRetry, child: const Text('Réessayer')),
          ],
        ],
      ),
    );
  }
}

String _shortId(String id) => id.length <= 8 ? id : id.substring(0, 8);
