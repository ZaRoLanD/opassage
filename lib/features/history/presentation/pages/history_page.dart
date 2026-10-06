import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:opassage/core/api/dio_provider.dart';
import 'package:opassage/core/router/app_router.dart';
import 'package:opassage/core/theme/app_theme.dart';
import 'package:opassage/features/booking/domain/models/reservation.dart';
import 'package:opassage/features/booking/presentation/providers/booking_notifier.dart';
import 'package:opassage/features/booking/presentation/utils/reservation_period_format.dart';
import 'package:opassage/core/widgets/confirm_dialog.dart';
import 'package:opassage/core/widgets/menu_back_handler.dart';
import 'package:opassage/core/widgets/opasseur_header_surface.dart';
import 'package:opassage/core/widgets/skeleton.dart';
import 'package:opassage/features/home/presentation/widgets/home_bottom_nav_bar.dart';
import 'package:opassage/shared/models/user_role.dart';

class HistoryPage extends ConsumerStatefulWidget {
  const HistoryPage({super.key});

  @override
  ConsumerState<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends ConsumerState<HistoryPage> {
  static const _pageBackground = Color(0xFFF8F7FC);
  static const _closedStatuses = {
    'COMPLETED',
    'CANCELLED',
    'REFUNDED',
    'REJECTED',
    'EXPIRED',
  };

  late Future<List<Reservation>> _reservationsFuture;
  final Set<String> _hiddenReservationIds = {};
  String _query = '';
  DateTimeRange? _dateRangeFilter;

  bool get _isHost =>
      ref.read(sessionManagerProvider).currentUser?.roles.contains(
            UserRole.hote,
          ) ??
      false;

  @override
  void initState() {
    super.initState();
    _reservationsFuture = _loadReservations();
  }

  Future<List<Reservation>> _loadReservations() {
    final user = ref.read(sessionManagerProvider).currentUser;
    final repository = ref.read(reservationRepositoryProvider);
    final isHost = user?.roles.contains(UserRole.hote) ?? false;
    return isHost
        ? repository.getHostReservations()
        : repository.getMyReservations();
  }

  Future<void> _refresh() async {
    setState(() => _reservationsFuture = _loadReservations());
    await _reservationsFuture;
  }

  Future<void> _pickDateRange() async {
    final picked = await showDateRangePicker(
      context: context,
      initialDateRange: _dateRangeFilter,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: Theme.of(context).colorScheme.copyWith(
                primary: AppColors.primary,
                onPrimary: AppColors.white,
              ),
        ),
        child: child!,
      ),
    );
    if (picked != null) {
      setState(() => _dateRangeFilter = picked);
    }
  }

  void _handleBottomNavTap(int index) {
    if (index == 0) {
      context.go(AppRoutes.home);
      return;
    }
    if (index == 1) {
      context.go(AppRoutes.orders);
      return;
    }
    if (index == 2) return;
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
    final compact = MediaQuery.sizeOf(context).width <= 360;
    final horizontalPadding = compact ? 16.0 : 30.0;
    return MenuBackHandler(
      child: Scaffold(
        backgroundColor: _pageBackground,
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
                        topSpacing: 26,
                        bottomSpacing: 58,
                        child: _HistoryHeader(),
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: _HistorySearchBar(
                        selectedRange: _dateRangeFilter,
                        onChanged: (value) =>
                            setState(() => _query = value.trim().toLowerCase()),
                        onFilterTap: _pickDateRange,
                        onClearDate: () =>
                            setState(() => _dateRangeFilter = null),
                      ),
                    ),
                    const SliverToBoxAdapter(child: SizedBox(height: 28)),
                    FutureBuilder<List<Reservation>>(
                      future: _reservationsFuture,
                      builder: (context, snapshot) {
                        if (snapshot.connectionState ==
                            ConnectionState.waiting) {
                          return const SliverToBoxAdapter(
                            child: _HistoryLoading(),
                          );
                        }

                        if (snapshot.hasError) {
                          return SliverToBoxAdapter(
                            child: _HistoryMessage(
                              icon: Icons.cloud_off_outlined,
                              title: 'Historique indisponible',
                              subtitle:
                                  'Impossible de charger les réservations.',
                              onRetry: _refresh,
                            ),
                          );
                        }

                        final reservations = _filter(snapshot.data ?? const []);
                        if (reservations.isEmpty) {
                          return const SliverToBoxAdapter(
                            child: _HistoryMessage(
                              icon: Icons.receipt_long_outlined,
                              title: 'Aucune réservation',
                              subtitle:
                                  'Vos réservations apparaîtront ici dès leur création.',
                            ),
                          );
                        }

                        return SliverPadding(
                          padding: EdgeInsets.symmetric(
                            horizontal: horizontalPadding,
                          ),
                          sliver: SliverList.separated(
                            itemCount: reservations.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: 24),
                            itemBuilder: (_, index) {
                              final reservation = reservations[index];
                              final card = _ReservationHistoryCard(
                                reservation: reservation,
                                onTap: () => context.go(
                                  AppRoutes.historyDetailPath(reservation.id),
                                ),
                              );
                              if (_isHost) return card;
                              return Dismissible(
                                key: ValueKey(reservation.id),
                                direction: DismissDirection.endToStart,
                                background: const _HideSwipeBackground(),
                                confirmDismiss: (_) =>
                                    _confirmHideReservation(reservation),
                                onDismissed: (_) =>
                                    _hideReservation(reservation),
                                child: card,
                              );
                            },
                          ),
                        );
                      },
                    ),
                    const SliverToBoxAdapter(child: SizedBox(height: 150)),
                  ],
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: HomeBottomNavBar(
                  currentIndex: 2,
                  onTap: _handleBottomNavTap,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<bool> _confirmHideReservation(Reservation reservation) async {
    final confirmed = await showConfirmDialog(
      context,
      icon: Icons.visibility_off_outlined,
      title: 'Cacher cette réservation\nde ton historique ?',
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
            content: Text('Impossible de cacher cette réservation.'),
          ),
        );
      }
      return false;
    }
  }

  void _hideReservation(Reservation reservation) {
    setState(() {
      _hiddenReservationIds.add(reservation.id);
    });

    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    final controller = messenger.showSnackBar(
      SnackBar(
        content: const Text('Réservation cachée de vos listes'),
        duration: const Duration(seconds: 4),
        action: SnackBarAction(
          label: 'Annuler',
          onPressed: () => _restoreReservation(reservation),
        ),
      ),
    );
    Future<void>.delayed(
      const Duration(seconds: 4),
      controller.close,
    );
  }

  Future<void> _restoreReservation(Reservation reservation) async {
    try {
      await ref.read(reservationRepositoryProvider).setReservationHidden(
            reservationId: reservation.id,
            hidden: false,
          );
      if (mounted) {
        setState(() => _hiddenReservationIds.remove(reservation.id));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Impossible de restaurer cette réservation.'),
          ),
        );
      }
    }
  }

  List<Reservation> _filter(List<Reservation> reservations) {
    return reservations.where((reservation) {
      if (_hiddenReservationIds.contains(reservation.id)) return false;
      if (!_closedStatuses.contains(reservation.status)) return false;

      if (_dateRangeFilter != null &&
          !_withinRange(reservation.createdAt, _dateRangeFilter!)) {
        return false;
      }

      if (_query.isEmpty) return true;

      final searchable = [
        reservation.reservationNumber,
        reservation.roomName,
        reservation.establishmentName,
        reservation.statusLabel,
        _dateLabel(reservation.createdAt),
        _shortDateLabel(reservation.createdAt),
      ].whereType<String>().join(' ').toLowerCase();
      return searchable.contains(_query);
    }).toList(growable: false);
  }

  bool _withinRange(DateTime date, DateTimeRange range) {
    final day = DateTime(date.year, date.month, date.day);
    final start =
        DateTime(range.start.year, range.start.month, range.start.day);
    final end = DateTime(range.end.year, range.end.month, range.end.day);
    return !day.isBefore(start) && !day.isAfter(end);
  }
}

class _HistoryHeader extends StatelessWidget {
  const _HistoryHeader();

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
              onPressed: () {
                if (context.canPop()) {
                  context.pop();
                } else {
                  context.go(AppRoutes.home);
                }
              },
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
          SizedBox(width: compact ? 16 : 40),
          Expanded(
            child: Text(
              'Historique',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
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

class _HistorySearchBar extends StatelessWidget {
  final DateTimeRange? selectedRange;
  final ValueChanged<String> onChanged;
  final VoidCallback onFilterTap;
  final VoidCallback onClearDate;

  const _HistorySearchBar({
    required this.selectedRange,
    required this.onChanged,
    required this.onFilterTap,
    required this.onClearDate,
  });

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width <= 360;
    final controlHeight = compact ? 60.0 : 68.0;
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: compact ? 16 : 30),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Container(
                  height: controlHeight,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF2F1F6),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFE1DFE7)),
                  ),
                  child: TextField(
                    onChanged: onChanged,
                    decoration: InputDecoration(
                      border: InputBorder.none,
                      prefixIcon: const Icon(
                        Icons.search,
                        size: 30,
                        color: AppColors.primary,
                      ),
                      prefixIconConstraints:
                          BoxConstraints(minWidth: compact ? 54 : 66),
                      hintText: 'Rechercher',
                      hintStyle: const TextStyle(
                        color: Color(0xFFA7A3AB),
                        fontSize: 17,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: onFilterTap,
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    width: controlHeight,
                    height: controlHeight,
                    decoration: BoxDecoration(
                      color: selectedRange == null
                          ? const Color(0xFFF2F1F6)
                          : AppColors.primary,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFE1DFE7)),
                    ),
                    child: Icon(
                      Icons.filter_alt_outlined,
                      size: compact ? 30 : 34,
                      color: selectedRange == null
                          ? const Color(0xFF8E8A92)
                          : AppColors.accent,
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (selectedRange != null) ...[
            const SizedBox(height: 12),
            InputChip(
              avatar: const Icon(Icons.event, size: 18),
              label: Text(
                '${_shortDateLabel(selectedRange!.start)} → '
                '${_shortDateLabel(selectedRange!.end)}',
              ),
              onDeleted: onClearDate,
              backgroundColor: AppColors.primary.withValues(alpha: 0.1),
              labelStyle: const TextStyle(
                color: AppColors.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ReservationHistoryCard extends StatelessWidget {
  final Reservation reservation;
  final VoidCallback onTap;

  const _ReservationHistoryCard({
    required this.reservation,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final style = _ReservationCardStyle.fromStatus(reservation.status);
    final compact = MediaQuery.sizeOf(context).width <= 360;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        decoration: BoxDecoration(
          color: AppColors.primary,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.primary),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withValues(alpha: 0.22),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        padding: EdgeInsets.fromLTRB(
          compact ? 16 : 20,
          compact ? 20 : 28,
          compact ? 16 : 18,
          compact ? 14 : 18,
        ),
        child: _ReservationCardContent(
          reservation: reservation,
          style: style,
        ),
      ),
    );
  }
}

class _ReservationCardContent extends StatelessWidget {
  final Reservation reservation;
  final _ReservationCardStyle style;

  const _ReservationCardContent({
    required this.reservation,
    required this.style,
  });

  @override
  Widget build(BuildContext context) {
    const titleColor = AppColors.accent;
    const labelColor = AppColors.white;
    const valueColor = AppColors.white;
    final dividerColor = AppColors.white.withValues(alpha: 0.72);
    final compact = MediaQuery.sizeOf(context).width <= 360;

    final heading = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          reservation.roomName,
          style: TextStyle(
            color: titleColor,
            fontSize: compact ? 20 : 23,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          reservation.establishmentName ?? 'Établissement',
          style: TextStyle(
            color: titleColor,
            fontSize: compact ? 17 : 19,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );

    final infoBlocks = <Widget>[
      _InfoBlock(
        icon: Icons.category_outlined,
        label: 'TYPE DE RÉSERVATION',
        value: _categoryLabel(reservation),
        labelColor: labelColor,
        valueColor: valueColor,
        compact: compact,
      ),
      _InfoBlock(
        icon: Icons.payments_outlined,
        label: 'TARIF',
        value: reservation.totalLabel,
        labelColor: labelColor,
        valueColor: valueColor,
        compact: compact,
      ),
      _InfoBlock(
        icon: Icons.schedule_outlined,
        label: 'DURÉE',
        value: reservationDurationLabel(reservation),
        labelColor: labelColor,
        valueColor: valueColor,
        compact: compact,
      ),
      _InfoBlock(
        icon: Icons.event_note_outlined,
        label: "DATE D'ÉMISSION",
        value: _dateLabel(reservation.createdAt),
        labelColor: labelColor,
        valueColor: valueColor,
        compact: compact,
      ),
      _InfoBlock(
        icon: Icons.event_available_outlined,
        label: 'ARRIVÉE',
        value: reservationDateTimeLabel(reservation.checkInAt),
        labelColor: labelColor,
        valueColor: valueColor,
        compact: compact,
      ),
      _InfoBlock(
        icon: Icons.event_busy_outlined,
        label: 'DÉPART',
        value: reservationDateTimeLabel(reservation.checkOutAt),
        labelColor: labelColor,
        valueColor: valueColor,
        compact: compact,
      ),
      _InfoBlock(
        icon: Icons.confirmation_number_outlined,
        label: 'RÉFÉRENCE',
        value: reservation.reservationNumber,
        labelColor: labelColor,
        valueColor: valueColor,
        compact: compact,
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (compact) ...[
          heading,
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: _StatusPill(
              label: style.label,
              icon: style.icon,
              background: AppColors.accent,
              foreground: AppColors.primary,
              expanded: true,
              compact: true,
            ),
          ),
        ] else
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: heading),
              const SizedBox(width: 12),
              _StatusPill(
                label: style.label,
                icon: style.icon,
                background: AppColors.accent,
                foreground: AppColors.primary,
              ),
            ],
          ),
        const SizedBox(height: 22),
        Divider(color: dividerColor, height: 1.5, thickness: 1.5),
        const SizedBox(height: 24),
        if (compact)
          for (var index = 0; index < infoBlocks.length; index++) ...[
            infoBlocks[index],
            if (index < infoBlocks.length - 1) const SizedBox(height: 14),
          ]
        else
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  children: [
                    infoBlocks[0],
                    const SizedBox(height: 18),
                    infoBlocks[1],
                    const SizedBox(height: 18),
                    infoBlocks[2],
                  ],
                ),
              ),
              const SizedBox(width: 22),
              Expanded(
                child: Column(
                  children: [
                    infoBlocks[3],
                    const SizedBox(height: 18),
                    infoBlocks[4],
                    const SizedBox(height: 18),
                    infoBlocks[5],
                    const SizedBox(height: 18),
                    infoBlocks[6],
                  ],
                ),
              ),
            ],
          ),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerRight,
          child: _DetailsLink(color: titleColor, compact: compact),
        ),
      ],
    );
  }
}

class _ReservationCardStyle {
  final String label;
  final IconData icon;
  final Color background;
  final Color pillBackground;
  final Color pillForeground;
  final bool isPrimary;

  const _ReservationCardStyle({
    required this.label,
    required this.icon,
    required this.background,
    required this.pillBackground,
    required this.pillForeground,
    this.isPrimary = false,
  });

  factory _ReservationCardStyle.fromStatus(String status) {
    switch (status) {
      case 'PENDING':
        return const _ReservationCardStyle(
          label: 'En attente',
          icon: Icons.schedule,
          background: Color(0xFFEDEDEE),
          pillBackground: AppColors.accent,
          pillForeground: AppColors.primary,
        );
      case 'APPROVED':
        return const _ReservationCardStyle(
          label: 'Disponible',
          icon: Icons.check_circle_outline,
          background: AppColors.white,
          pillBackground: Color(0xFFDDF8C9),
          pillForeground: Color(0xFF47712D),
          isPrimary: true,
        );
      case 'CONFIRMED':
      case 'CHECKED_IN':
        return const _ReservationCardStyle(
          label: 'Confirmée',
          icon: Icons.check_circle_outline,
          background: Color(0xFFEDEDEE),
          pillBackground: AppColors.primary,
          pillForeground: AppColors.accent,
        );
      case 'COMPLETED':
        return const _ReservationCardStyle(
          label: 'Usée',
          icon: Icons.done_all,
          background: AppColors.white,
          pillBackground: Color(0xFFE7E0EC),
          pillForeground: AppColors.primary,
        );
      case 'REJECTED':
        return const _ReservationCardStyle(
          label: 'Refusée',
          icon: Icons.close,
          background: AppColors.white,
          pillBackground: Color(0xFFE90B2F),
          pillForeground: AppColors.white,
        );
      case 'CANCELLED':
        return const _ReservationCardStyle(
          label: 'Indisponible',
          icon: Icons.close,
          background: AppColors.white,
          pillBackground: Color(0xFFE90B2F),
          pillForeground: AppColors.white,
        );
      case 'EXPIRED':
        return const _ReservationCardStyle(
          label: 'Annulée automatiquement',
          icon: Icons.timer_off_outlined,
          background: AppColors.white,
          pillBackground: Color(0xFFE90B2F),
          pillForeground: AppColors.white,
        );
      default:
        return _ReservationCardStyle(
          label: status,
          icon: Icons.info_outline,
          background: AppColors.white,
          pillBackground: AppColors.greyLight,
          pillForeground: AppColors.primary,
        );
    }
  }
}

class _InfoBlock extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color labelColor;
  final Color valueColor;
  final bool compact;

  const _InfoBlock({
    required this.icon,
    required this.label,
    required this.value,
    required this.labelColor,
    required this.valueColor,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: valueColor, size: 18),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    color: labelColor,
                    fontSize: compact ? 11.5 : 12.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          Text(
            value,
            style: TextStyle(
              color: valueColor,
              fontSize: compact ? 14 : 15,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color background;
  final Color foreground;
  final bool expanded;
  final bool compact;

  const _StatusPill({
    required this.label,
    required this.icon,
    required this.background,
    required this.foreground,
    this.expanded = false,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final labelText = Text(
      label,
      maxLines: compact ? 2 : 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        color: foreground,
        fontSize: compact ? 14 : 15,
        fontWeight: FontWeight.w800,
      ),
    );
    return Container(
      constraints: BoxConstraints(minHeight: compact ? 36 : 40),
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 10 : 13,
        vertical: compact ? 7 : 0,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: compact ? 18 : 20, color: foreground),
          const SizedBox(width: 6),
          if (expanded) Expanded(child: labelText) else labelText,
        ],
      ),
    );
  }
}

class _DetailsLink extends StatelessWidget {
  final Color color;
  final bool compact;

  const _DetailsLink({required this.color, this.compact = false});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'Détails',
          style: TextStyle(
            color: color,
            fontSize: compact ? 17 : 19,
            fontWeight: FontWeight.w800,
          ),
        ),
        SizedBox(width: compact ? 8 : 14),
        Icon(Icons.chevron_right, color: color, size: compact ? 28 : 32),
      ],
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
        borderRadius: BorderRadius.circular(16),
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

class _HistoryLoading extends StatelessWidget {
  const _HistoryLoading();

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width <= 360;
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: compact ? 16 : 30),
      child: const Column(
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

class _HistoryMessage extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Future<void> Function()? onRetry;

  const _HistoryMessage({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width <= 360;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        compact ? 16 : 30,
        compact ? 52 : 80,
        compact ? 16 : 30,
        0,
      ),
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
            TextButton(
              onPressed: onRetry,
              child: const Text('Réessayer'),
            ),
          ],
        ],
      ),
    );
  }
}

String _categoryLabel(Reservation reservation) {
  switch (reservation.pricingType) {
    case 'REPOS':
      return 'Dayuse/Repos';
    case 'HALF_DAY':
      return 'Demie (1/2) journée';
    case 'SHORT_STAY':
      return 'Court séjour';
    case 'LONG_STAY':
      return 'Long séjour';
    default:
      return 'Réservation';
  }
}

String _dateLabel(DateTime date) {
  return DateFormat('dd MMM yyyy', 'fr_FR').format(date);
}

String _shortDateLabel(DateTime date) {
  return DateFormat('dd/MM/yyyy').format(date);
}
