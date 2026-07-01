import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:opassage/core/api/dio_provider.dart';
import 'package:opassage/core/router/app_router.dart';
import 'package:opassage/core/theme/app_theme.dart';
import 'package:opassage/features/booking/domain/models/reservation.dart';
import 'package:opassage/features/booking/presentation/providers/booking_notifier.dart';
import 'package:opassage/features/home/presentation/widgets/home_bottom_nav_bar.dart';
import 'package:opassage/shared/models/user_role.dart';

class OrdersPage extends ConsumerStatefulWidget {
  const OrdersPage({super.key});

  @override
  ConsumerState<OrdersPage> createState() => _OrdersPageState();
}

class _OrdersPageState extends ConsumerState<OrdersPage> {
  static const _background = Color(0xFFF8F7FC);
  static const _statuses = <_OrderStatusFilter>[
    _OrderStatusFilter(null, 'Toutes'),
    _OrderStatusFilter('PENDING', 'En attente'),
    _OrderStatusFilter('APPROVED', 'AcceptÃƒÂ©es'),
    _OrderStatusFilter('CONFIRMED', 'ConfirmÃƒÂ©es'),
    _OrderStatusFilter('CHECKED_IN', 'En cours'),
    _OrderStatusFilter('COMPLETED', 'TerminÃƒÂ©es'),
    _OrderStatusFilter('CANCELLED', 'AnnulÃƒÂ©es'),
    _OrderStatusFilter('REFUNDED', 'RemboursÃƒÂ©es'),
    _OrderStatusFilter('REJECTED', 'RefusÃƒÂ©es'),
    _OrderStatusFilter('EXPIRED', 'ExpirÃƒÂ©es'),
  ];

  late Future<List<Reservation>> _ordersFuture;
  String? _selectedStatus;

  @override
  void initState() {
    super.initState();
    _ordersFuture = _loadOrders();
  }

  Future<List<Reservation>> _loadOrders() {
    final user = ref.read(sessionManagerProvider).currentUser;
    final repository = ref.read(reservationRepositoryProvider);
    final isHost = user?.roles.contains(UserRole.hote) ?? false;
    return isHost
        ? repository.getHostReservations()
        : repository.getMyReservations();
  }

  Future<void> _refresh() async {
    setState(() => _ordersFuture = _loadOrders());
    await _ordersFuture;
  }

  void _handleBottomNavTap(int index) {
    if (index == 0) {
      context.go(AppRoutes.home);
      return;
    }
    if (index == 1) return;
    if (index == 2) {
      context.go(AppRoutes.history);
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Cette section sera branchÃƒÂ©e prochainement.'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      body: SafeArea(
        child: Stack(
          children: [
            RefreshIndicator(
              color: AppColors.primary,
              onRefresh: _refresh,
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  const SliverToBoxAdapter(child: SizedBox(height: 24)),
                  const SliverToBoxAdapter(child: _OrdersHeader()),
                  const SliverToBoxAdapter(child: SizedBox(height: 22)),
                  FutureBuilder<List<Reservation>>(
                    future: _ordersFuture,
                    builder: (context, snapshot) {
                      final allOrders = snapshot.data ?? const <Reservation>[];
                      return SliverToBoxAdapter(
                        child: _StatusFilterBar(
                          statuses: _statuses,
                          selectedStatus: _selectedStatus,
                          counts: _statusCounts(allOrders),
                          onSelected: (status) => setState(
                            () => _selectedStatus = status,
                          ),
                        ),
                      );
                    },
                  ),
                  const SliverToBoxAdapter(child: SizedBox(height: 18)),
                  FutureBuilder<List<Reservation>>(
                    future: _ordersFuture,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const SliverToBoxAdapter(
                          child: _OrdersLoading(),
                        );
                      }

                      if (snapshot.hasError) {
                        return SliverToBoxAdapter(
                          child: _OrdersMessage(
                            icon: Icons.cloud_off_outlined,
                            title: 'Commandes indisponibles',
                            subtitle: 'Impossible de charger vos commandes.',
                            onRetry: _refresh,
                          ),
                        );
                      }

                      final orders = _filter(snapshot.data ?? const []);
                      if (orders.isEmpty) {
                        return SliverToBoxAdapter(
                          child: _OrdersMessage(
                            icon: Icons.receipt_long_outlined,
                            title: 'Aucune commande',
                            subtitle: _selectedStatus == null
                                ? 'Vos commandes apparaÃƒÂ®tront ici.'
                                : 'Aucune commande pour ce statut.',
                          ),
                        );
                      }

                      return SliverPadding(
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        sliver: SliverList.separated(
                          itemCount: orders.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 14),
                          itemBuilder: (_, index) => _OrderCard(
                            reservation: orders[index],
                            onTap: () => context.go(
                              AppRoutes.orderDetailPath(orders[index].id),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                  const SliverToBoxAdapter(child: SizedBox(height: 128)),
                ],
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: HomeBottomNavBar(
                currentIndex: 1,
                onTap: _handleBottomNavTap,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Map<String, int> _statusCounts(List<Reservation> reservations) {
    final counts = <String, int>{};
    for (final reservation in reservations) {
      counts.update(reservation.status, (value) => value + 1,
          ifAbsent: () => 1);
    }
    return counts;
  }

  List<Reservation> _filter(List<Reservation> reservations) {
    final filtered = _selectedStatus == null
        ? reservations
        : reservations.where((r) => r.status == _selectedStatus).toList();
    filtered.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return filtered;
  }
}

class _OrderStatusFilter {
  final String? status;
  final String label;

  const _OrderStatusFilter(this.status, this.label);
}

class _OrdersHeader extends StatelessWidget {
  const _OrdersHeader();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Row(
        children: [
          SizedBox(
            width: 52,
            height: 52,
            child: OutlinedButton(
              onPressed: () => context.go(AppRoutes.home),
              style: OutlinedButton.styleFrom(
                padding: EdgeInsets.zero,
                side: const BorderSide(color: AppColors.primary, width: 2),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: const Icon(
                Icons.arrow_back_ios_new,
                color: AppColors.primary,
                size: 22,
              ),
            ),
          ),
          const SizedBox(width: 22),
          const Text(
            'Mes commandes',
            style: TextStyle(
              color: AppColors.primary,
              fontSize: 34,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusFilterBar extends StatelessWidget {
  final List<_OrderStatusFilter> statuses;
  final String? selectedStatus;
  final Map<String, int> counts;
  final ValueChanged<String?> onSelected;

  const _StatusFilterBar({
    required this.statuses,
    required this.selectedStatus,
    required this.counts,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final total = counts.values.fold<int>(0, (sum, value) => sum + value);

    return SizedBox(
      height: 48,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 24),
        itemCount: statuses.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (_, index) {
          final filter = statuses[index];
          final selected = filter.status == selectedStatus;
          final count =
              filter.status == null ? total : counts[filter.status] ?? 0;

          return ChoiceChip(
            selected: selected,
            onSelected: (_) => onSelected(filter.status),
            label: Text('${filter.label}  $count'),
            showCheckmark: false,
            backgroundColor: AppColors.white,
            selectedColor: AppColors.primary,
            labelStyle: TextStyle(
              color: selected ? AppColors.accent : AppColors.primary,
              fontSize: 13,
              fontWeight: FontWeight.w800,
            ),
            side: BorderSide(
              color: selected ? AppColors.primary : AppColors.greyLight,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
            ),
          );
        },
      ),
    );
  }
}

class _OrderCard extends StatelessWidget {
  final Reservation reservation;
  final VoidCallback onTap;

  const _OrderCard({required this.reservation, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final style = _OrderStatusStyle.fromStatus(reservation.status);
    final dateFormat = DateFormat('dd/MM/yyyy HH:mm');

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          decoration: BoxDecoration(
            color: style.background,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: style.borderColor),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 12,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          reservation.roomName,
                          style: TextStyle(
                            color: style.titleColor,
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          reservation.establishmentName ?? 'Etablissement',
                          style: TextStyle(
                            color: style.textColor,
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  _StatusPill(style: style),
                ],
              ),
              const SizedBox(height: 14),
              Divider(color: style.dividerColor, height: 1),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: _OrderInfo(
                      icon: Icons.confirmation_number_outlined,
                      label: 'Commande',
                      value: reservation.reservationNumber.isEmpty
                          ? reservation.id
                          : reservation.reservationNumber,
                      color: style.textColor,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _OrderInfo(
                      icon: Icons.payments_outlined,
                      label: 'Tarif',
                      value: reservation.totalLabel,
                      color: style.textColor,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: _OrderInfo(
                      icon: Icons.event_available_outlined,
                      label: 'ArrivÃƒÂ©e',
                      value: dateFormat.format(reservation.checkInAt),
                      color: style.textColor,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _OrderInfo(
                      icon: Icons.schedule_outlined,
                      label: 'Emission',
                      value: DateFormat('dd/MM/yyyy')
                          .format(reservation.createdAt),
                      color: style.textColor,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Align(
                alignment: Alignment.centerRight,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'DÃƒÂ©tails',
                      style: TextStyle(
                        color: style.detailsColor,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    Icon(Icons.chevron_right, color: style.detailsColor),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  final _OrderStatusStyle style;

  const _StatusPill({required this.style});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: style.pillBackground,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(style.icon, size: 15, color: style.pillForeground),
          const SizedBox(width: 5),
          Text(
            style.label,
            style: TextStyle(
              color: style.pillForeground,
              fontSize: 12,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

class _OrderInfo extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _OrderInfo({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 17, color: color),
        const SizedBox(width: 7),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label.toUpperCase(),
                style: TextStyle(
                  color: color.withValues(alpha: 0.78),
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                value,
                style: TextStyle(
                  color: color,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _OrderStatusStyle {
  final String label;
  final IconData icon;
  final Color background;
  final Color borderColor;
  final Color titleColor;
  final Color textColor;
  final Color detailsColor;
  final Color dividerColor;
  final Color pillBackground;
  final Color pillForeground;

  const _OrderStatusStyle({
    required this.label,
    required this.icon,
    required this.background,
    required this.borderColor,
    required this.titleColor,
    required this.textColor,
    required this.detailsColor,
    required this.dividerColor,
    required this.pillBackground,
    required this.pillForeground,
  });

  factory _OrderStatusStyle.fromStatus(String status) {
    switch (status) {
      case 'PENDING':
        return _light(
          label: 'En attente',
          icon: Icons.hourglass_top,
          pillBackground: const Color(0xFFFFF0C2),
          pillForeground: const Color(0xFF7A5300),
        );
      case 'APPROVED':
        return _light(
          label: 'AcceptÃƒÂ©e',
          icon: Icons.task_alt,
          pillBackground: const Color(0xFFDDF8C9),
          pillForeground: const Color(0xFF47712D),
        );
      case 'CONFIRMED':
        return _primary(label: 'ConfirmÃƒÂ©e', icon: Icons.verified_outlined);
      case 'CHECKED_IN':
        return _primary(label: 'En cours', icon: Icons.login_outlined);
      case 'COMPLETED':
        return _light(
          label: 'TerminÃƒÂ©e',
          icon: Icons.done_all,
          pillBackground: const Color(0xFFE7E0EC),
          pillForeground: AppColors.primary,
        );
      case 'CANCELLED':
        return _danger(label: 'AnnulÃƒÂ©e', icon: Icons.cancel_outlined);
      case 'REFUNDED':
        return _light(
          label: 'RemboursÃƒÂ©e',
          icon: Icons.replay_circle_filled_outlined,
          pillBackground: const Color(0xFFDCEFFF),
          pillForeground: const Color(0xFF185B8F),
        );
      case 'REJECTED':
        return _danger(label: 'RefusÃƒÂ©e', icon: Icons.close);
      case 'EXPIRED':
        return _danger(label: 'ExpirÃƒÂ©e', icon: Icons.timer_off_outlined);
      default:
        return _light(
          label: status,
          icon: Icons.info_outline,
          pillBackground: AppColors.greyLight,
          pillForeground: AppColors.primary,
        );
    }
  }

  factory _OrderStatusStyle._({
    required String label,
    required IconData icon,
    required Color background,
    required Color borderColor,
    required Color titleColor,
    required Color textColor,
    required Color detailsColor,
    required Color dividerColor,
    required Color pillBackground,
    required Color pillForeground,
  }) {
    return _OrderStatusStyle(
      label: label,
      icon: icon,
      background: background,
      borderColor: borderColor,
      titleColor: titleColor,
      textColor: textColor,
      detailsColor: detailsColor,
      dividerColor: dividerColor,
      pillBackground: pillBackground,
      pillForeground: pillForeground,
    );
  }

  static _OrderStatusStyle _primary(
      {required String label, required IconData icon}) {
    return _OrderStatusStyle._(
      label: label,
      icon: icon,
      background: AppColors.primary,
      borderColor: AppColors.primary,
      titleColor: AppColors.accent,
      textColor: AppColors.white,
      detailsColor: AppColors.accent,
      dividerColor: AppColors.white.withValues(alpha: 0.72),
      pillBackground: AppColors.accent,
      pillForeground: AppColors.primary,
    );
  }

  static _OrderStatusStyle _light({
    required String label,
    required IconData icon,
    required Color pillBackground,
    required Color pillForeground,
  }) {
    return _OrderStatusStyle._(
      label: label,
      icon: icon,
      background: AppColors.white,
      borderColor: const Color(0xFFE7E2EC),
      titleColor: AppColors.primary,
      textColor: AppColors.textPrimary,
      detailsColor: AppColors.primary,
      dividerColor: AppColors.primary.withValues(alpha: 0.18),
      pillBackground: pillBackground,
      pillForeground: pillForeground,
    );
  }

  static _OrderStatusStyle _danger(
      {required String label, required IconData icon}) {
    return _OrderStatusStyle._(
      label: label,
      icon: icon,
      background: AppColors.white,
      borderColor: const Color(0xFFF0D6DD),
      titleColor: AppColors.primary,
      textColor: AppColors.textPrimary,
      detailsColor: AppColors.primary,
      dividerColor: AppColors.primary.withValues(alpha: 0.18),
      pillBackground: const Color(0xFFE90B2F),
      pillForeground: AppColors.white,
    );
  }
}

class _OrdersLoading extends StatelessWidget {
  const _OrdersLoading();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.only(top: 90),
      child: Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      ),
    );
  }
}

class _OrdersMessage extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Future<void> Function()? onRetry;

  const _OrdersMessage({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(32, 90, 32, 0),
      child: Column(
        children: [
          Icon(icon, color: AppColors.primary, size: 42),
          const SizedBox(height: 14),
          Text(
            title,
            style: const TextStyle(
              color: AppColors.primary,
              fontSize: 20,
              fontWeight: FontWeight.w900,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 13,
              fontWeight: FontWeight.w600,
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
              child: const Text('RÃƒÂ©essayer'),
            ),
          ],
        ],
      ),
    );
  }
}
