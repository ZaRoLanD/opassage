import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:opassage/core/router/app_router.dart';
import 'package:opassage/core/theme/app_theme.dart';
import 'package:opassage/core/utils/image_url.dart';
import 'package:opassage/core/utils/toast_service.dart';
import 'package:opassage/core/widgets/app_network_image.dart';
import 'package:opassage/core/widgets/skeleton.dart';
import 'package:opassage/features/hote/domain/models/host_models.dart';
import 'package:opassage/features/hote/presentation/providers/hote_providers.dart';
import 'package:opassage/features/hote/presentation/utils/hote_error_message.dart';
import 'package:opassage/features/hote/presentation/utils/reservation_format.dart';
import 'package:opassage/features/hote/presentation/widgets/hote_page_header.dart';
import 'package:opassage/features/hote/presentation/widgets/host_guest_review_sheet.dart';
import 'package:opassage/features/hote/presentation/widgets/reject_reason_sheet.dart';
import 'package:opassage/features/notifications/presentation/utils/host_notification_target.dart';

String _normalizeFilter(String? filter) {
  return switch (filter) {
    'PENDING' || 'CONFIRMED' || 'CHECKED_IN' || 'FULFILLED' => filter!,
    'UPCOMING' => 'CONFIRMED',
    _ => 'ALL',
  };
}

class HoteReservationsPage extends ConsumerStatefulWidget {
  final VoidCallback? onBackToHome;
  final String? initialFilter;

  const HoteReservationsPage({
    super.key,
    this.onBackToHome,
    this.initialFilter,
  });

  @override
  ConsumerState<HoteReservationsPage> createState() =>
      _HoteReservationsPageState();
}

class _HoteReservationsPageState extends ConsumerState<HoteReservationsPage>
    with WidgetsBindingObserver {
  late String _filter = _normalizeFilter(widget.initialFilter);
  String _search = '';
  Timer? _searchDebounce;
  final _searchController = TextEditingController();
  final Set<String> _busy = {};
  final _scrollController = ScrollController();
  StreamSubscription<RemoteMessage>? _notificationSubscription;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _scrollController.addListener(_loadMoreNearBottom);
    _notificationSubscription = FirebaseMessaging.onMessage.listen((message) {
      if (isHostReservationNotificationType(message.data['type'])) {
        _invalidateReservations();
      }
    });
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_notificationSubscription?.cancel());
    _scrollController
      ..removeListener(_loadMoreNearBottom)
      ..dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _invalidateReservations();
    }
  }

  void _invalidateReservations() {
    if (!mounted) return;
    ref.invalidate(hoteReservationsProvider);
    ref.invalidate(hoteReservationsPagerProvider);
    ref.invalidate(hoteStatsProvider);
    ref.invalidate(hoteDashboardProvider);
  }

  Future<void> _refreshReservations() async {
    ref.invalidate(hoteReservationsProvider);
    ref.invalidate(hoteStatsProvider);
    ref.invalidate(hoteDashboardProvider);
    ref.invalidate(hoteReservationsPagerProvider);
    final _ = await ref.read(hoteReservationsPagerProvider(_query).future);
  }

  @override
  void didUpdateWidget(covariant HoteReservationsPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialFilter != null &&
        widget.initialFilter != oldWidget.initialFilter) {
      _searchDebounce?.cancel();
      _searchController.clear();
      setState(() {
        _search = '';
        _filter = _normalizeFilter(widget.initialFilter);
      });
    }
  }

  void _loadMoreNearBottom() {
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    if (position.extentAfter < 360) {
      ref.read(hoteReservationsPagerProvider(_query).notifier).loadMore();
    }
  }

  HostReservationQuery get _query => (
        status: switch (_filter) {
          'ALL' => null,
          'FULFILLED' => 'COMPLETED',
          _ => _filter,
        },
        search: _search.trim(),
      );

  void _onSearchChanged(String value) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 350), () {
      if (mounted) setState(() => _search = value.trim());
    });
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
    final comment = await showRejectReasonSheet(context);
    if (comment == null) return;
    await _run(
        r.id,
        () => ref.read(hoteRepositoryProvider).reject(r.id, comment: comment),
        'Réservation rejetée.');
  }

  Future<void> _reviewOpasseur(HostReservation r) async {
    final draft = await showHostGuestReviewSheet(
      context,
      clientName: r.opasseurName,
    );
    if (draft == null || !mounted) return;
    await _run(
      r.id,
      () => ref.read(hoteRepositoryProvider).reviewOpasseur(
            reservationId: r.id,
            rating: draft.rating,
            comment: draft.comment,
          ),
      'Avis enregistré pour le suivi de cet O’Passeur.',
    );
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
      ref.invalidate(hoteReservationsPagerProvider);
      ref.invalidate(hoteStatsProvider);
      ref.invalidate(hoteDashboardProvider);
    } catch (e) {
      if (mounted) {
        ToastService.error(
            context, hoteFriendlyError(e, fallback: 'Action impossible'));
      }
    } finally {
      if (mounted) setState(() => _busy.remove(id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final reservations = ref.watch(hoteReservationsPagerProvider(_query));
    final stats = ref.watch(hoteStatsProvider).valueOrNull;

    int? countOf(String filter) => switch (filter) {
          'PENDING' => stats?.of('PENDING'),
          'CONFIRMED' => stats?.of('CONFIRMED'),
          'CHECKED_IN' => stats?.of('CHECKED_IN'),
          'FULFILLED' => stats?.of('COMPLETED'),
          _ => stats?.total,
        };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        HotePageHeader(
          title: 'Mes réservations',
          onBack: widget.onBackToHome,
        ),
        // Recherche
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
          child: TextField(
            controller: _searchController,
            onChanged: _onSearchChanged,
            decoration: InputDecoration(
              hintText: 'Numéro, client, chambre, établissement',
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
                count: countOf('CONFIRMED'),
                selected: _filter == 'CONFIRMED',
                onTap: () => setState(() => _filter = 'CONFIRMED'),
              ),
              _Tab(
                label: 'En cours',
                count: countOf('CHECKED_IN'),
                selected: _filter == 'CHECKED_IN',
                onTap: () => setState(() => _filter = 'CHECKED_IN'),
              ),
              _Tab(
                label: 'Fournies',
                count: countOf('FULFILLED'),
                selected: _filter == 'FULFILLED',
                onTap: () => setState(() => _filter = 'FULFILLED'),
              ),
            ],
          ),
        ),
        Expanded(
          child: reservations.when(
            loading: () => SkeletonCardList(
              itemBuilder: (_) => const _ReservationCardSkeleton(),
            ),
            error: (e, _) => _ErrorRetry(
              message: hoteFriendlyError(e),
              onRetry: () =>
                  ref.invalidate(hoteReservationsPagerProvider(_query)),
            ),
            data: (page) {
              final items = page.items;
              return RefreshIndicator(
                color: AppColors.primary,
                onRefresh: _refreshReservations,
                child: items.isEmpty && !page.hasMore
                    ? ListView(
                        controller: _scrollController,
                        physics: const AlwaysScrollableScrollPhysics(),
                        children: [
                          SizedBox(
                            height: MediaQuery.sizeOf(context).height * 0.5,
                            child: _Empty(filter: _filter, search: _search),
                          ),
                        ],
                      )
                    : ListView.separated(
                        controller: _scrollController,
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
                        itemCount: items.length +
                            (page.hasMore ||
                                    page.isLoadingMore ||
                                    page.loadMoreError != null
                                ? 1
                                : 0),
                        separatorBuilder: (_, __) => const SizedBox(height: 12),
                        itemBuilder: (context, i) {
                          if (i >= items.length) {
                            return _LoadMoreTile(
                              loading: page.isLoadingMore,
                              error: page.loadMoreError,
                              onRetry: () => ref
                                  .read(hoteReservationsPagerProvider(_query)
                                      .notifier)
                                  .loadMore(),
                            );
                          }
                          return _ReservationCard(
                            reservation: items[i],
                            busy: _busy.contains(items[i].id),
                            onApprove: () => _approve(items[i]),
                            onReject: () => _reject(items[i]),
                            onReview: () => _reviewOpasseur(items[i]),
                          );
                        },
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
  final int? count;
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
                      fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
                      color: selected
                          ? AppColors.primary
                          : AppColors.textSecondary,
                    ),
                  ),
                  if (count != null) ...[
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
                ],
              ),
              const SizedBox(height: 4),
              Container(
                height: 3,
                width: 40,
                decoration: BoxDecoration(
                  color: selected ? AppColors.primary : Colors.transparent,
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
  final VoidCallback onReview;

  const _ReservationCard({
    required this.reservation,
    required this.busy,
    required this.onApprove,
    required this.onReject,
    required this.onReview,
  });

  @override
  Widget build(BuildContext context) {
    final r = reservation;
    final photo = ImageUrl.resolve(r.roomCoverPhotoUrl);
    final pricing = pricingLabels[r.pricingType];
    final location = [r.city, r.neighborhood]
        .whereType<String>()
        .where((value) => value.trim().isNotEmpty)
        .join(', ');
    final isResidence = r.establishmentType == 'RESIDENCE_MEUBLEE';
    final features = r.roomFeatures.take(3).join(' · ');

    return GestureDetector(
      onTap: () => context.push(
        AppRoutes.hoteReservationDetail,
        extra: r,
      ),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFFF2F1F4),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withValues(alpha: 0.18),
              blurRadius: 12,
              offset: const Offset(0, 5),
            ),
          ],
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
                    child: AppNetworkImage(
                      imageUrl: photo,
                      width: 110,
                      height: 96,
                      fallback: const _PhotoFallback(),
                    ),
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
                        ],
                      ),
                      const SizedBox(height: 4),
                      if (pricing != null)
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.accent,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              pricing,
                              style: const TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        ),
                      if (pricing != null) const SizedBox(height: 4),
                      if (location.isNotEmpty) _Bullet(location),
                      if (isResidence && r.totalRooms != null)
                        _Bullet(
                          '${r.totalRooms} ${r.totalRooms == 1 ? 'pièce' : 'pièces'}',
                        ),
                      if (features.isNotEmpty) _Bullet(features),
                      if (r.checkInAt != null && r.checkOutAt != null)
                        _Bullet(
                          '${shortDateFormat.format(r.checkInAt!)} ${timeFormat.format(r.checkInAt!)}'
                          ' → ${shortDateFormat.format(r.checkOutAt!)} ${timeFormat.format(r.checkOutAt!)} ${durationLabel(r)}',
                        ),
                    ],
                  ),
                ),
              ],
            ),
            Divider(
              height: 20,
              color: AppColors.white.withValues(alpha: 0.9),
            ),
            Padding(
              padding: const EdgeInsets.only(left: 122),
              child: Row(
                children: [
                  const Icon(
                    Icons.person_outline,
                    size: 17,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      r.opasseurName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.black,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Divider(
              height: 20,
              color: AppColors.white.withValues(alpha: 0.9),
            ),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${fcfaFormat.format(r.totalAmount)} FCFA',
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w900,
                          color: AppColors.black,
                        ),
                      ),
                      Row(
                        children: [
                          const Icon(
                            Icons.schedule,
                            size: 12,
                            color: AppColors.textSecondary,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            emittedAgo(r.createdAt),
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: AppColors.textSecondary,
                            ),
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
                            strokeWidth: 2.5,
                            color: AppColors.accent,
                          ),
                        )
                      : Row(
                          children: [
                            FilledButton.icon(
                              style: FilledButton.styleFrom(
                                backgroundColor: AppColors.accent,
                                foregroundColor: AppColors.primary,
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 12),
                              ),
                              onPressed: onApprove,
                              icon: const Icon(Icons.check, size: 16),
                              label: const Text(
                                'Disponible',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            FilledButton.icon(
                              style: FilledButton.styleFrom(
                                backgroundColor: AppColors.white,
                                foregroundColor: AppColors.primary,
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 12),
                              ),
                              onPressed: onReject,
                              icon: const Icon(Icons.close, size: 16),
                              label: const Text(
                                'Indisponible',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        )
                else
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppColors.accent,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      r.status == 'APPROVED'
                          ? 'En attente de paiement / confirmation'
                          : statusLabels[r.status] ?? r.status,
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
              ],
            ),
            if (r.status == 'COMPLETED') ...[
              const SizedBox(height: 12),
              if (r.hostReviewSubmitted)
                const Text(
                  'Avis sur le client envoyé',
                  style: TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                )
              else
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: busy ? null : onReview,
                    icon: const Icon(Icons.rate_review_outlined, size: 18),
                    label: const Text('Donner un avis sur le client'),
                  ),
                ),
            ],
          ],
        ),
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
          const Text(
            '·  ',
            style: TextStyle(
              color: AppColors.black,
              fontWeight: FontWeight.w900,
            ),
          ),
          Expanded(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppColors.black,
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
      child: const Icon(Icons.bed_outlined, color: AppColors.grey, size: 32),
    );
  }
}

class _Empty extends StatelessWidget {
  final String filter;
  final String search;

  const _Empty({required this.filter, required this.search});

  @override
  Widget build(BuildContext context) {
    final message = search.isNotEmpty
        ? 'Aucune réservation ne correspond à cette recherche.'
        : switch (filter) {
            'PENDING' =>
              'Aucune demande reçue.\nLes nouvelles réservations apparaîtront ici.',
            'CONFIRMED' => 'Aucun séjour confirmé à venir.',
            'CHECKED_IN' => 'Aucun client actuellement sur place.',
            'FULFILLED' => 'Aucune réservation fournie pour le moment.',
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

class _ReservationCardSkeleton extends StatelessWidget {
  const _ReservationCardSkeleton();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.greyLight,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.08),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: const Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SkeletonBox(width: 110, height: 96),
              SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SkeletonLine(widthFactor: 0.8, height: 17),
                    SizedBox(height: 8),
                    SkeletonBox(width: 92, height: 22),
                    SizedBox(height: 8),
                    SkeletonLine(widthFactor: 0.68),
                    SizedBox(height: 7),
                    SkeletonLine(widthFactor: 0.9),
                    SizedBox(height: 7),
                    SkeletonLine(widthFactor: 0.75),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: 12),
          Divider(height: 1, color: AppColors.white),
          SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              SkeletonBox(width: 112, height: 20),
              SkeletonBox(width: 96, height: 34),
            ],
          ),
          SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: SkeletonBox(width: 82, height: 11),
          ),
        ],
      ),
    );
  }
}

class _LoadMoreTile extends StatelessWidget {
  final bool loading;
  final Object? error;
  final VoidCallback onRetry;

  const _LoadMoreTile({
    required this.loading,
    required this.error,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    if (error != null) {
      return Center(
        child: TextButton.icon(
          onPressed: onRetry,
          icon: const Icon(Icons.refresh),
          label: const Text('Charger la suite'),
        ),
      );
    }

    if (loading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 18),
        child: Center(
          child: CircularProgressIndicator(
            color: AppColors.primary,
            strokeWidth: 2.5,
          ),
        ),
      );
    }

    return Center(
      child: TextButton(
        onPressed: onRetry,
        child: const Text('Charger la suite'),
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
              style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
              onPressed: onRetry,
              child: const Text('Réessayer'),
            ),
          ],
        ),
      ),
    );
  }
}
