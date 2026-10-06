import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:opassage/core/api/dio_provider.dart';
import 'package:opassage/core/router/app_router.dart';
import 'package:opassage/core/theme/app_theme.dart';
import 'package:opassage/core/widgets/confirm_dialog.dart';
import 'package:opassage/core/widgets/menu_back_handler.dart';
import 'package:opassage/core/widgets/opasseur_header_surface.dart';
import 'package:opassage/core/widgets/skeleton.dart';
import 'package:opassage/features/booking/domain/models/reservation.dart';
import 'package:opassage/features/booking/presentation/providers/booking_notifier.dart';
import 'package:opassage/features/booking/presentation/utils/reservation_period_format.dart';
import 'package:opassage/features/home/presentation/widgets/home_bottom_nav_bar.dart';
import 'package:opassage/shared/models/user_role.dart';

class OrdersPage extends ConsumerStatefulWidget {
  final String? initialStatus;

  const OrdersPage({super.key, this.initialStatus});

  @override
  ConsumerState<OrdersPage> createState() => _OrdersPageState();
}

class _OrdersPageState extends ConsumerState<OrdersPage> {
  static const _background = Color(0xFFF8F7FC);
  static const _statuses = <_OrderStatusFilter>[
    _OrderStatusFilter(null, 'Toutes'),
    _OrderStatusFilter('PENDING', 'En attente'),
    _OrderStatusFilter('APPROVED', 'Acceptées'),
    _OrderStatusFilter('CONFIRMED', 'Confirmées'),
    _OrderStatusFilter('CHECKED_IN', 'En cours'),
    _OrderStatusFilter('COMPLETED', 'Terminées'),
    _OrderStatusFilter('CANCELLED', 'Annulées'),
    _OrderStatusFilter('REFUNDED', 'Remboursées'),
    _OrderStatusFilter('REJECTED', 'Refusées'),
    _OrderStatusFilter('EXPIRED', 'Expirées'),
  ];

  late Future<List<Reservation>> _ordersFuture;
  late String? _selectedStatus;
  final Set<String> _hiddenOrderIds = {};

  bool get _isHost =>
      ref.read(sessionManagerProvider).currentUser?.roles.contains(
            UserRole.hote,
          ) ??
      false;

  @override
  void initState() {
    super.initState();
    _selectedStatus = widget.initialStatus;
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
    if (index == 3) {
      context.go(AppRoutes.favorites);
      return;
    }
    if (index == 4) {
      context.go(AppRoutes.profile);
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Cette section sera branchée prochainement.'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return MenuBackHandler(
      child: Scaffold(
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
                    const SliverToBoxAdapter(
                      child: OpasseurHeaderSurface(
                        topSpacing: 24,
                        bottomSpacing: 22,
                        child: _OrdersHeader(),
                      ),
                    ),
                    FutureBuilder<List<Reservation>>(
                      future: _ordersFuture,
                      builder: (context, snapshot) {
                        final allOrders =
                            snapshot.data ?? const <Reservation>[];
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
                        if (snapshot.connectionState ==
                            ConnectionState.waiting) {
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
                                  ? 'Vos commandes apparaîtront ici.'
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
                            itemBuilder: (_, index) {
                              final order = orders[index];
                              final card = _OrderCard(
                                reservation: order,
                                onTap: () => context.push(
                                  AppRoutes.orderDetailPath(order.id),
                                ),
                              );
                              if (_isHost) return card;
                              return Dismissible(
                                key: ValueKey(order.id),
                                direction: DismissDirection.endToStart,
                                background: const _HideSwipeBackground(),
                                confirmDismiss: (_) => _confirmHideOrder(order),
                                onDismissed: (_) => _hideOrder(order),
                                child: card,
                              );
                            },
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
            .where((reservation) => !_hiddenOrderIds.contains(reservation.id))
            .toList()
        : reservations
            .where((reservation) =>
                reservation.status == _selectedStatus &&
                !_hiddenOrderIds.contains(reservation.id))
            .toList();
    filtered.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return filtered;
  }

  Future<bool> _confirmHideOrder(Reservation reservation) async {
    final confirmed = await showConfirmDialog(
      context,
      icon: Icons.visibility_off_outlined,
      title: 'Cacher cette commande\nde la liste ?',
    );
    if (confirmed != true || !mounted) return false;

    try {
      await ref.read(reservationRepositoryProvider).setReservationHidden(
            reservationId: reservation.id,
            hidden: true,
          );
      return true;
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Impossible de cacher cette commande.'),
          ),
        );
      }
      return false;
    }
  }

  void _hideOrder(Reservation reservation) {
    setState(() => _hiddenOrderIds.add(reservation.id));

    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    final controller = messenger.showSnackBar(
      SnackBar(
        content: const Text('Commande cachée de vos listes'),
        duration: const Duration(seconds: 4),
        action: SnackBarAction(
          label: 'Annuler',
          onPressed: () => _restoreOrder(reservation),
        ),
      ),
    );
    Future<void>.delayed(
      const Duration(seconds: 4),
      controller.close,
    );
  }

  Future<void> _restoreOrder(Reservation reservation) async {
    try {
      await ref.read(reservationRepositoryProvider).setReservationHidden(
            reservationId: reservation.id,
            hidden: false,
          );
      if (mounted) {
        setState(() => _hiddenOrderIds.remove(reservation.id));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Impossible de restaurer cette commande.'),
          ),
        );
      }
    }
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
          const Expanded(
            child: Text(
              'Mes commandes',
              style: TextStyle(
                color: AppColors.primary,
                fontSize: 24,
                fontWeight: FontWeight.w900,
              ),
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
    final style = _OrderStatusStyle.fromStatus(reservation.status).held();
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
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
                          reservation.establishmentName ?? 'établissement',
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
              if (reservation.status == 'REJECTED') ...[
                const SizedBox(height: 14),
                _RejectionNotice(
                  message: reservation.rejectionMessage,
                  onSearchAgain: () => context.push(AppRoutes.search),
                ),
              ],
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
                      label: 'Période',
                      value: reservationCompactPeriodLabel(reservation),
                      color: style.textColor,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _OrderInfo(
                      icon: Icons.schedule_outlined,
                      label: 'émission',
                      value: DateFormat('dd/MM/yyyy')
                          .format(reservation.createdAt),
                      color: style.textColor,
                    ),
                  ),
                ],
              ),
              if (reservation.status == 'COMPLETED') ...[
                const SizedBox(height: 14),
                Divider(color: style.dividerColor, height: 1),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: _OrderInfo(
                        icon: Icons.check_circle_outline,
                        label: 'Acompte payé',
                        value: reservation.confirmedDepositLabel,
                        color: style.textColor,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _OrderInfo(
                        icon: Icons.access_time,
                        label: 'Date de paiement',
                        value: reservation.paidAt != null
                            ? DateFormat('dd/MM/yyyy HH:mm')
                                .format(reservation.paidAt!)
                            : '—',
                        color: style.textColor,
                      ),
                    ),
                  ],
                ),
                if (reservation.paymentProviderLabel != null) ...[
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: _OrderInfo(
                          icon: Icons.payment_outlined,
                          label: 'Moyen de paiement',
                          value: reservation.paymentProviderLabel!,
                          color: style.textColor,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _OrderInfo(
                          icon: Icons.tag_outlined,
                          label: 'Référence',
                          value: reservation.paymentReference ?? '—',
                          color: style.textColor,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
              const SizedBox(height: 14),
              Align(
                alignment: Alignment.centerRight,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Détails',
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

class _HideSwipeBackground extends StatelessWidget {
  const _HideSwipeBackground();

  @override
  Widget build(BuildContext context) {
    return Container(
      alignment: Alignment.centerRight,
      padding: const EdgeInsets.only(right: 24),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(18),
      ),
      child: const Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.visibility_off_outlined,
            color: AppColors.white,
            size: 30,
          ),
          SizedBox(height: 4),
          Text(
            'Cacher',
            style: TextStyle(
              color: AppColors.white,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _RejectionNotice extends StatelessWidget {
  final String message;
  final VoidCallback onSearchAgain;

  const _RejectionNotice({
    required this.message,
    required this.onSearchAgain,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFDECEC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFF3B9B9)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.error_outline,
                color: Color(0xFFC53030),
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  message,
                  style: const TextStyle(
                    color: Color(0xFF9B2C2C),
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            height: 38,
            child: OutlinedButton.icon(
              onPressed: onSearchAgain,
              icon: const Icon(Icons.search, size: 18),
              label: const Text(
                'Chercher une autre chambre',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFF9B2C2C),
                side: const BorderSide(color: Color(0xFFC53030)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ),
        ],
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
                maxLines: 3,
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
          label: 'Acceptée',
          icon: Icons.task_alt,
          pillBackground: const Color(0xFFDDF8C9),
          pillForeground: const Color(0xFF47712D),
        );
      case 'CONFIRMED':
        return _light(
          label: 'Confirmée',
          icon: Icons.verified_outlined,
          pillBackground: AppColors.primary,
          pillForeground: AppColors.accent,
        );
      case 'CHECKED_IN':
        return _light(
          label: 'En cours',
          icon: Icons.login_outlined,
          pillBackground: AppColors.primary,
          pillForeground: AppColors.accent,
        );
      case 'COMPLETED':
        return _light(
          label: 'Terminée',
          icon: Icons.done_all,
          pillBackground: const Color(0xFFE7E0EC),
          pillForeground: AppColors.primary,
        );
      case 'CANCELLED':
        return _danger(label: 'Annulée', icon: Icons.cancel_outlined);
      case 'REFUNDED':
        return _light(
          label: 'Remboursée',
          icon: Icons.replay_circle_filled_outlined,
          pillBackground: const Color(0xFFDCEFFF),
          pillForeground: const Color(0xFF185B8F),
        );
      case 'REJECTED':
        return _danger(label: 'Refusée', icon: Icons.close);
      case 'EXPIRED':
        return _danger(label: 'Expirée', icon: Icons.timer_off_outlined);
      default:
        return _light(
          label: status,
          icon: Icons.info_outline,
          pillBackground: AppColors.greyLight,
          pillForeground: AppColors.primary,
        );
    }
  }

  _OrderStatusStyle held() => _OrderStatusStyle(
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

  static _OrderStatusStyle _light({
    required String label,
    required IconData icon,
    required Color pillBackground,
    required Color pillForeground,
  }) {
    return _OrderStatusStyle(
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
    return _OrderStatusStyle(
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
      padding: EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        children: [
          ReservationCardSkeleton(),
          SizedBox(height: 14),
          ReservationCardSkeleton(),
          SizedBox(height: 14),
          ReservationCardSkeleton(),
        ],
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
              child: const Text('Réessayer'),
            ),
          ],
        ],
      ),
    );
  }
}
