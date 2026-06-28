import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:opassage/core/router/app_router.dart';
import 'package:opassage/core/theme/app_theme.dart';
import 'package:opassage/features/home/domain/models/home_room.dart';
import 'package:opassage/features/search/domain/models/map_establishment.dart';
import 'package:opassage/features/search/presentation/providers/search_notifier.dart';

// ── Enum filtres pricingType ──────────────────────

enum PricingFilter {
  repos(
    label: 'Repos / Dayuse (1H/2H/3H)',
    icon: Icons.bedtime_outlined,
    types: ['REPOS'],
  ),
  courtLong(
    label: 'Court / Long Séjour',
    icon: Icons.bed_outlined,
    types: ['SHORT_STAY', 'LONG_STAY'],
  ),
  halfDay(
    label: 'Demi Journée',
    icon: Icons.wb_twilight,
    types: ['HALF_DAY'],
  );

  final String label;
  final IconData icon;
  final List<String> types;

  const PricingFilter({
    required this.label,
    required this.icon,
    required this.types,
  });

  bool matches(String? pricingType) => types.contains(pricingType);
}

// ── Provider ──────────────────────────────────────

/// Charge toutes les chambres de l'établissement (tous pricingTypes).
final _establishmentRoomsProvider = FutureProvider.family<List<HomeRoom>,
    MapEstablishment>((ref, establishment) async {
  return ref.watch(searchRepositoryProvider).getRoomsForEstablishment(
        establishmentId: establishment.id,
        city: establishment.city,
        neighborhood: establishment.neighborhood,
      );
});

// ── Page ──────────────────────────────────────────

class EstablishmentRoomsPage extends ConsumerStatefulWidget {
  final MapEstablishment establishment;

  const EstablishmentRoomsPage({super.key, required this.establishment});

  @override
  ConsumerState<EstablishmentRoomsPage> createState() =>
      _EstablishmentRoomsPageState();
}

class _EstablishmentRoomsPageState
    extends ConsumerState<EstablishmentRoomsPage> {
  PricingFilter _selected = PricingFilter.repos;

  @override
  Widget build(BuildContext context) {
    final asyncRooms =
        ref.watch(_establishmentRoomsProvider(widget.establishment));

    return Scaffold(
      backgroundColor: AppColors.background,
      body: CustomScrollView(
        slivers: [
          // ── SliverAppBar ─────────────────────────
          SliverAppBar(
            expandedHeight:
                widget.establishment.coverPhotoUrl != null ? 220 : 120,
            pinned: true,
            backgroundColor: AppColors.primary,
            leading: GestureDetector(
              onTap: () => Navigator.of(context).pop(),
              child: Container(
                margin: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.3),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.arrow_back, color: AppColors.white),
              ),
            ),
            flexibleSpace: FlexibleSpaceBar(
              title: Text(
                widget.establishment.name,
                style: const TextStyle(
                  color: AppColors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  shadows: [Shadow(color: Colors.black45, blurRadius: 6)],
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              background: widget.establishment.coverPhotoUrl != null
                  ? Image.network(
                      widget.establishment.coverPhotoUrl!,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) =>
                          Container(color: AppColors.primary),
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
                  // Type badge
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      widget.establishment.typeLabel,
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
                        '${widget.establishment.neighborhood}, ${widget.establishment.city}',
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

          // ── Chips pricingType ─────────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(top: 16, bottom: 4),
              child: SizedBox(
                height: 44,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: PricingFilter.values.map((filter) {
                    final isSelected = _selected == filter;
                    return Padding(
                      padding: const EdgeInsets.only(right: 10),
                      child: _FilterChip(
                        filter: filter,
                        isSelected: isSelected,
                        onTap: () => setState(() => _selected = filter),
                      ),
                    );
                  }).toList(),
                ),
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
            data: (allRooms) {
              final rooms = allRooms
                  .where((r) => _selected.matches(r.pricingType))
                  .toList();

              if (rooms.isEmpty) {
                return SliverFillRemaining(
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.hotel_outlined,
                            size: 48,
                            color: AppColors.primary.withOpacity(0.3)),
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

// ── Chip filtre ───────────────────────────────────

class _FilterChip extends StatelessWidget {
  final PricingFilter filter;
  final bool isSelected;
  final VoidCallback onTap;

  const _FilterChip({
    required this.filter,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : AppColors.white,
          borderRadius: BorderRadius.circular(30),
          border: Border.all(
            color: isSelected ? AppColors.primary : AppColors.accent,
            width: 1.8,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: AppColors.primary.withOpacity(0.25),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  )
                ]
              : [],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              filter.icon,
              size: 16,
              color: AppColors.accent,
            ),
            const SizedBox(width: 6),
            Text(
              filter.label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: isSelected ? AppColors.white : AppColors.primary,
              ),
            ),
          ],
        ),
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
              color: Colors.black.withOpacity(0.06),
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
                child: room.coverPhotoUrl != null
                    ? Image.network(
                        room.coverPhotoUrl!,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => _placeholder(),
                      )
                    : _placeholder(),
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
                              color: AppColors.textPrimary,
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
                      label: 'Tarifs en semaine',
                      price: _formatPrice(room.weekdayPrice),
                    ),
                    const SizedBox(height: 4),

                    // ── Prix weekend ──────────────
                    _PriceRow(
                      label: 'Tarifs en weekend',
                      price: _formatPrice(room.weekendPrice),
                      isWeekend: true,
                    ),
                  ],
                ),
              ),
            ),

            // Flèche
            const Padding(
              padding: EdgeInsets.only(right: 12),
              child: Icon(Icons.chevron_right,
                  color: AppColors.primary, size: 20),
            ),
          ],
        ),
      ),
    );
  }

  Widget _placeholder() => Container(
        color: AppColors.primary.withOpacity(0.08),
        child: Center(
          child: Icon(
            Icons.home_work_outlined,
            color: AppColors.primary.withOpacity(0.3),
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
            color: isWeekend ? AppColors.primary : AppColors.textPrimary,
          ),
        ),
      ],
    );
  }
}
