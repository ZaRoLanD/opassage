import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:opassage/core/router/app_router.dart';
import 'package:opassage/core/theme/app_theme.dart';
import 'package:opassage/core/widgets/app_network_image.dart';
import 'package:opassage/features/home/domain/models/home_room.dart';
import 'package:opassage/features/profile/premium_subscriptions_provider.dart';
import 'package:opassage/features/search/domain/models/map_establishment.dart';
import 'package:opassage/features/search/presentation/providers/search_notifier.dart';

// ── Provider ──────────────────────────────────────

/// Conserve les chambres associées à l'établissement affiché sur la carte.
final _establishmentRoomsProvider =
    FutureProvider.family<List<HomeRoom>, MapEstablishment>(
        (ref, establishment) async {
  return establishment.rooms;
});

// ── Page ──────────────────────────────────────────

class EstablishmentRoomsPage extends ConsumerWidget {
  final MapEstablishment establishment;

  const EstablishmentRoomsPage({super.key, required this.establishment});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isPremium = ref.watch(isOpasseurPremiumProvider);
    final asyncRooms = ref.watch(_establishmentRoomsProvider(establishment));
    final pricingFilter = ref.watch(
      searchNotifierProvider.select((state) => state.pricingFilter),
    );

    return Scaffold(
      backgroundColor: AppColors.background,
      body: CustomScrollView(
        slivers: [
          // ── SliverAppBar ─────────────────────────
          SliverAppBar(
            expandedHeight: establishment.coverPhotoUrl != null ? 220 : 120,
            pinned: true,
            backgroundColor: isPremium ? AppColors.accent : AppColors.primary,
            leading: GestureDetector(
              onTap: () => Navigator.of(context).pop(),
              child: Container(
                margin: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.3),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.arrow_back, color: AppColors.white),
              ),
            ),
            flexibleSpace: FlexibleSpaceBar(
              title: Text(
                establishment.name,
                style: TextStyle(
                  color: isPremium && establishment.coverPhotoUrl == null
                      ? AppColors.primary
                      : AppColors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  shadows: [Shadow(color: Colors.black45, blurRadius: 6)],
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              background: establishment.coverPhotoUrl != null
                  ? AppNetworkImage(
                      imageUrl: establishment.coverPhotoUrl,
                      fallback: Container(color: AppColors.primary),
                    )
                  : Container(color: AppColors.primary),
            ),
          ),

          // ── Infos établissement ───────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      establishment.typeLabel,
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(Icons.location_on_outlined,
                          size: 15, color: AppColors.textSecondary),
                      const SizedBox(width: 4),
                      Text(
                        '${establishment.neighborhood}, ${establishment.city}',
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // ── Liste des chambres ────────────────────
          asyncRooms.when(
            loading: () => const SliverFillRemaining(
              child: Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              ),
            ),
            error: (e, _) => SliverFillRemaining(
              child: Center(
                child: Text(
                  'Impossible de charger les chambres.',
                  style: const TextStyle(color: AppColors.textSecondary),
                ),
              ),
            ),
            data: (_) {
              final rooms = establishment.roomsForFilter(pricingFilter);
              if (rooms.isEmpty) {
                return SliverFillRemaining(
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.hotel_outlined,
                            size: 48,
                            color: AppColors.primary.withValues(alpha: 0.3)),
                        const SizedBox(height: 12),
                        Text(
                          'Aucune chambre pour ce type de séjour.',
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 14,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                );
              }

              return SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) => Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: _RoomPricingCard(
                        room: rooms[index],
                        onTap: () => context.push(
                          AppRoutes.roomDetailPath(rooms[index].roomId),
                          extra: pricingFilter,
                        ),
                      ),
                    ),
                    childCount: rooms.length,
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

// ── Carte chambre avec prix ───────────────────────

class _RoomPricingCard extends StatelessWidget {
  final HomeRoom room;
  final VoidCallback onTap;

  const _RoomPricingCard({required this.room, required this.onTap});

  String _formatPrice(double? p) {
    if (p == null) return '—';
    final s = p.round().toString();
    final buf = StringBuffer();
    for (int i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) buf.write(' ');
      buf.write(s[i]);
    }
    return '${buf.toString()} FCFA';
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            // ── Photo ──────────────────────────────
            ClipRRect(
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(16),
                bottomLeft: Radius.circular(16),
              ),
              child: SizedBox(
                width: 110,
                height: 110,
                child: AppNetworkImage(
                  imageUrl: room.coverPhotoUrl,
                  width: 110,
                  height: 110,
                  fallback: _placeholder(),
                ),
              ),
            ),

            // ── Infos ───────────────────────────────
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Nom + badge Express
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            room.roomName,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (room.isExpress)
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppColors.accent,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Text(
                              'Express',
                              style: TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                      ],
                    ),

                    const SizedBox(height: 8),

                    // ── Prix semaine ──────────────
                    _PriceRow(
                      label: 'Semaine',
                      price: room.weekdayPriceLine.isNotEmpty
                          ? room.weekdayPriceLine
                          : _formatPrice(room.weekdayPrice),
                    ),
                    const SizedBox(height: 4),

                    // ── Prix weekend ──────────────
                    _PriceRow(
                      label: 'Weekend',
                      price: room.weekendPriceLine.isNotEmpty
                          ? room.weekendPriceLine
                          : _formatPrice(room.weekendPrice),
                      isWeekend: true,
                    ),
                  ],
                ),
              ),
            ),

            // Flèche
            const Padding(
              padding: EdgeInsets.only(right: 12),
              child:
                  Icon(Icons.chevron_right, color: AppColors.primary, size: 20),
            ),
          ],
        ),
      ),
    );
  }

  Widget _placeholder() => Container(
        color: AppColors.primary.withValues(alpha: 0.08),
        child: Center(
          child: Icon(
            Icons.home_work_outlined,
            color: AppColors.primary.withValues(alpha: 0.3),
            size: 32,
          ),
        ),
      );
}

class _PriceRow extends StatelessWidget {
  final String label;
  final String price;
  final bool isWeekend;

  const _PriceRow({
    required this.label,
    required this.price,
    this.isWeekend = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 10,
            color: AppColors.textSecondary,
          ),
        ),
        Text(
          price,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: AppColors.primary,
          ),
        ),
      ],
    );
  }
}
