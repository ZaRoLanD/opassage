import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:opassage/core/router/app_router.dart';
import 'package:opassage/core/theme/app_theme.dart';
import 'package:opassage/core/utils/image_url.dart';
import 'package:opassage/core/utils/toast_service.dart';
import 'package:opassage/core/widgets/skeleton.dart';
import 'package:opassage/features/hote/domain/models/host_models.dart';
import 'package:opassage/features/hote/presentation/providers/hote_providers.dart';
import 'package:opassage/features/hote/presentation/utils/hote_error_message.dart';
import 'package:opassage/features/hote/presentation/widgets/hote_page_header.dart';
import 'package:opassage/features/hote/presentation/widgets/hote_swipe_delete_background.dart';

final _fcfa = NumberFormat('#,##0', 'fr_FR');

/// « Liste des espaces » — toutes les chambres de l'hôte, avec photo,
/// tarif, équipements et capacité (maquette).
class HoteRoomsPage extends ConsumerStatefulWidget {
  const HoteRoomsPage({super.key});

  @override
  ConsumerState<HoteRoomsPage> createState() => _HoteRoomsPageState();
}

class _HoteRoomsPageState extends ConsumerState<HoteRoomsPage> {
  String _search = '';
  String? _typeFilter; // null = tous, HOTEL, RESIDENCE_MEUBLEE
  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_loadMoreNearBottom);
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_loadMoreNearBottom)
      ..dispose();
    super.dispose();
  }

  void _loadMoreNearBottom() {
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    if (position.extentAfter < 360) {
      ref.read(hoteRoomsPagerProvider.notifier).loadMore();
    }
  }

  Future<void> _openAddRoom() async {
    List<HostEstablishment> establishments;
    try {
      establishments = await ref.read(hoteEstablishmentsProvider.future);
    } catch (error) {
      if (!mounted) return;
      ToastService.error(
        context,
        hoteFriendlyError(error, fallback: 'Residences indisponibles'),
      );
      return;
    }

    if (!mounted) return;
    if (establishments.isEmpty) {
      ToastService.info(
        context,
        "Ajoute d'abord une residence avant de creer une chambre.",
      );
      return;
    }

    if (establishments.length == 1) {
      context.push(AppRoutes.hoteAddRoom, extra: establishments.first);
      return;
    }

    final selected = await showModalBottomSheet<HostEstablishment>(
      context: context,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Choisir une residence',
                style: TextStyle(
                  color: AppColors.primary,
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 12),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: establishments.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final item = establishments[index];
                    final location = [
                      item.neighborhood,
                      item.city,
                    ].whereType<String>().join(', ');
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(
                        Icons.home_work_outlined,
                        color: AppColors.primary,
                      ),
                      title: Text(
                        item.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      subtitle: location.isEmpty
                          ? null
                          : Text(
                              location,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                      onTap: () => Navigator.of(context).pop(item),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );

    if (!mounted || selected == null) return;
    context.push(AppRoutes.hoteAddRoom, extra: selected);
  }

  @override
  Widget build(BuildContext context) {
    final rooms = ref.watch(hoteRoomsPagerProvider);

    return Scaffold(
      backgroundColor: AppColors.white,
      floatingActionButton: FloatingActionButton(
        tooltip: 'Ajouter une chambre',
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.accent,
        onPressed: _openAddRoom,
        child: const Icon(Icons.add),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const HotePageHeader(
            title: 'Liste des espaces',
          ),
          // Filtre par type + recherche
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
            child: Row(
              children: [
                Container(
                  decoration: BoxDecoration(
                    color: _typeFilter == null
                        ? AppColors.white
                        : AppColors.primary,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: PopupMenuButton<String>(
                    tooltip: 'Filtrer par type',
                    icon: Icon(
                      Icons.filter_alt_outlined,
                      color: _typeFilter == null
                          ? AppColors.grey
                          : AppColors.accent,
                    ),
                    onSelected: (v) =>
                        setState(() => _typeFilter = v == 'ALL' ? null : v),
                    itemBuilder: (ctx) => [
                      _typeItem('ALL', 'Tous les types',
                          selected: _typeFilter == null),
                      _typeItem('HOTEL', 'Hôtel',
                          selected: _typeFilter == 'HOTEL'),
                      _typeItem('RESIDENCE_MEUBLEE', 'Résidence meublée',
                          selected: _typeFilter == 'RESIDENCE_MEUBLEE'),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    onChanged: (v) => setState(() => _search = v),
                    decoration: InputDecoration(
                      hintText: 'Recherche',
                      prefixIcon:
                          const Icon(Icons.search, color: AppColors.grey),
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
              ],
            ),
          ),
          Expanded(
            child: rooms.when(
              loading: () => SkeletonCardList(
                itemBuilder: (_) => const _RoomCardSkeleton(),
              ),
              error: (e, _) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        hoteFriendlyError(e, fallback: 'Espaces indisponibles'),
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: AppColors.textSecondary),
                      ),
                      const SizedBox(height: 12),
                      FilledButton(
                        style: FilledButton.styleFrom(
                            backgroundColor: AppColors.primary),
                        onPressed: () => ref.invalidate(hoteRoomsPagerProvider),
                        child: const Text('Réessayer'),
                      ),
                    ],
                  ),
                ),
              ),
              data: (page) {
                final q = _search.trim().toLowerCase();
                final all = page.items;
                var items = _typeFilter == null
                    ? all
                    : all
                        .where((r) => r.establishmentType == _typeFilter)
                        .toList();
                if (q.isNotEmpty) {
                  items = items
                      .where((r) =>
                          r.name.toLowerCase().contains(q) ||
                          r.establishmentName.toLowerCase().contains(q) ||
                          (r.city ?? '').toLowerCase().contains(q) ||
                          (r.neighborhood ?? '').toLowerCase().contains(q))
                      .toList();
                }
                if (items.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.bed_outlined,
                            size: 48, color: AppColors.grey),
                        const SizedBox(height: 12),
                        Text(
                          q.isEmpty
                              ? "Aucun espace enregistré pour le moment."
                              : 'Aucun espace ne correspond à « $_search ».',
                          textAlign: TextAlign.center,
                          style:
                              const TextStyle(color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                  );
                }
                return RefreshIndicator(
                  color: AppColors.primary,
                  onRefresh: () async =>
                      ref.refresh(hoteRoomsPagerProvider.future),
                  child: ListView.separated(
                    controller: _scrollController,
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
                              .read(hoteRoomsPagerProvider.notifier)
                              .loadMore(),
                        );
                      }
                      return _RoomCard(items[i]);
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

PopupMenuItem<String> _typeItem(String value, String label,
    {required bool selected}) {
  return PopupMenuItem<String>(
    value: value,
    child: Row(
      children: [
        Icon(
          selected ? Icons.check_circle : Icons.circle_outlined,
          size: 18,
          color: selected ? AppColors.primary : AppColors.grey,
        ),
        const SizedBox(width: 8),
        Text(label),
      ],
    ),
  );
}

class _ReviewBadge extends StatelessWidget {
  final HostRoom room;

  const _ReviewBadge({required this.room});

  @override
  Widget build(BuildContext context) {
    final rating = room.averageRating;
    final hasReviews = rating != null && room.reviewCount > 0;
    final label = hasReviews
        ? '${rating.toStringAsFixed(1)} (${room.reviewCount} avis)'
        : 'Aucun avis';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.accent.withValues(alpha: 0.28),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            hasReviews ? Icons.star_rounded : Icons.star_border_rounded,
            size: 15,
            color: hasReviews ? AppColors.primary : AppColors.textSecondary,
          ),
          const SizedBox(width: 4),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: hasReviews ? AppColors.primary : AppColors.textSecondary,
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _RoomCardSkeleton extends StatelessWidget {
  const _RoomCardSkeleton();

  @override
  Widget build(BuildContext context) {
    const details = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SkeletonLine(widthFactor: 0.82, height: 18),
        SizedBox(height: 8),
        SkeletonLine(widthFactor: 0.65),
        SizedBox(height: 12),
        SkeletonLine(widthFactor: 0.48, height: 22),
        SizedBox(height: 10),
        SkeletonLine(widthFactor: 0.72, height: 16),
        SizedBox(height: 12),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            SkeletonBox(width: 58, height: 22),
            SkeletonBox(width: 70, height: 22),
            SkeletonBox(width: 54, height: 22),
          ],
        ),
        SizedBox(height: 12),
        SkeletonLine(widthFactor: 0.55),
        SizedBox(height: 12),
        SkeletonLine(widthFactor: 0.9, height: 30),
      ],
    );

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(16),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth < 350) {
            return const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SkeletonBox(width: double.infinity, height: 170),
                SizedBox(height: 8),
                SkeletonLine(widthFactor: 0.58, height: 16),
                SizedBox(height: 12),
                details,
              ],
            );
          }

          final imageWidth =
              (constraints.maxWidth * 0.38).clamp(130.0, 165.0).toDouble();
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: imageWidth,
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AspectRatio(
                      aspectRatio: 1.08,
                      child: SkeletonBox(height: double.infinity),
                    ),
                    SizedBox(height: 8),
                    SkeletonLine(widthFactor: 0.8, height: 16),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(child: details),
            ],
          );
        },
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

class _RoomCard extends ConsumerWidget {
  final HostRoom room;

  const _RoomCard(this.room);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final photo = ImageUrl.resolve(room.coverPhotoUrl);
    final displayPricings = room.displayPricings;
    final cardFeatures = room.cardFeatures.take(5).toList(growable: false);
    final location =
        [room.neighborhood, room.city].whereType<String>().join(', ');
    final screenWidth = MediaQuery.sizeOf(context).width;
    final fontScale = (screenWidth / 390).clamp(0.88, 1.05).toDouble();

    Widget imageColumn(double width, {required double aspectRatio}) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: SizedBox(
                width: width,
                child: AspectRatio(
                  aspectRatio: aspectRatio,
                  child: photo != null
                      ? Image.network(
                          photo,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => const _PhotoFallback(),
                        )
                      : const _PhotoFallback(),
                ),
              ),
            ),
            const SizedBox(height: 6),
            SizedBox(
              width: width,
              child: Text(
                room.establishmentName,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w900,
                  fontSize: 15 * fontScale,
                  height: 1.1,
                ),
              ),
            ),
          ],
        );

    final details = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          room.name,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: AppColors.primary,
            fontWeight: FontWeight.w800,
            fontSize: 17 * fontScale,
            height: 1.12,
          ),
        ),
        if (location.isNotEmpty)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.only(top: 1),
                child: Icon(
                  Icons.location_on,
                  size: 14,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: 2),
              Expanded(
                child: Text(
                  location,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5 * fontScale,
                    color: AppColors.textSecondary,
                    height: 1.15,
                  ),
                ),
              ),
            ],
          ),
        const SizedBox(height: 6),
        _ReviewBadge(room: room),
        const SizedBox(height: 4),
        if (displayPricings.isNotEmpty)
          ...displayPricings.map(
            (pricing) => Padding(
              padding: const EdgeInsets.only(bottom: 2),
              child: Text.rich(
                TextSpan(
                  text: '${_fcfa.format(pricing.weekdayPrice)} FCFA ',
                  style: TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w900,
                    fontSize: 16 * fontScale,
                  ),
                  children: [
                    TextSpan(
                      text: pricing.unitLabel,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 13 * fontScale,
                      ),
                    ),
                  ],
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        const SizedBox(height: 8),
        if (cardFeatures.isNotEmpty)
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: cardFeatures
                .map(
                  (feature) => _RoomCardBadge(
                    label: feature,
                    icon: _iconForCardFeature(feature),
                  ),
                )
                .toList(growable: false),
          ),
        const SizedBox(height: 8),
        Text(
          '${room.capacity} adulte${room.capacity > 1 ? 's' : ''}',
          style: TextStyle(
            fontSize: 13.5 * fontScale,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 2,
          runSpacing: 2,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            if (room.isSponsored)
              const _RoomCardBadge(
                label: 'Sponsorisé',
                icon: Icons.star_rounded,
              ),
            TextButton.icon(
              onPressed: () =>
                  context.push(AppRoutes.hoteRoomDetailPath(room.id)),
              icon: const Icon(Icons.help_outline, size: 16),
              label: const Text('Détails'),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.primary,
                textStyle: TextStyle(
                  fontSize: 13 * fontScale,
                  fontWeight: FontWeight.w900,
                ),
                padding: const EdgeInsets.symmetric(horizontal: 5),
                minimumSize: const Size(0, 36),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
            ),
            TextButton.icon(
              onPressed: () =>
                  context.push(AppRoutes.hoteEditRoomPath(room.id)),
              icon: const Icon(Icons.edit_note, size: 18),
              label: const Text('Modifier'),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.primary,
                textStyle: TextStyle(
                  fontSize: 13 * fontScale,
                  fontWeight: FontWeight.w900,
                ),
                padding: const EdgeInsets.symmetric(horizontal: 5),
                minimumSize: const Size(0, 36),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
            ),
          ],
        ),
      ],
    );

    return Dismissible(
      key: ValueKey('host-room-${room.id}'),
      direction: DismissDirection.endToStart,
      background: const SizedBox(),
      secondaryBackground: const HoteSwipeDeleteBackground(),
      confirmDismiss: (_) => _confirmAndDelete(context, ref),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(16),
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final useVerticalLayout = constraints.maxWidth < 350;

            if (useVerticalLayout) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  imageColumn(constraints.maxWidth, aspectRatio: 16 / 9),
                  const SizedBox(height: 10),
                  details,
                ],
              );
            }

            final imageWidth =
                (constraints.maxWidth * 0.38).clamp(130.0, 165.0).toDouble();
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                imageColumn(imageWidth, aspectRatio: 1.08),
                const SizedBox(width: 12),
                Expanded(child: details),
              ],
            );
          },
        ),
      ),
    );
  }

  Future<bool> _confirmAndDelete(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Supprimer cet espace ?'),
        content: Text(
          'La chambre "${room.name}" sera supprimée si elle n’a aucune réservation.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFE53935),
              foregroundColor: AppColors.white,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );

    if (confirmed != true) return false;

    try {
      await ref.read(hoteRepositoryProvider).deleteRoom(room.id);
      ref.invalidate(hoteRoomsProvider);
      ref.invalidate(hoteRoomsPagerProvider);
      ref.invalidate(hoteEstablishmentsProvider);
      ref.invalidate(hoteEstablishmentsPagerProvider);
      ref.invalidate(hoteDashboardProvider);
      if (context.mounted) {
        ToastService.success(context, 'Espace supprimé.');
      }
      return true;
    } catch (error) {
      if (context.mounted) {
        ToastService.error(context, hoteFriendlyError(error));
      }
      return false;
    }
  }
}

class _RoomCardBadge extends StatelessWidget {
  final String label;
  final IconData icon;

  const _RoomCardBadge({required this.label, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: AppColors.accent),
          const SizedBox(width: 3),
          Text(
            label,
            style: const TextStyle(
              color: AppColors.accent,
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

IconData _iconForCardFeature(String feature) => switch (feature) {
      'Wi-Fi' => Icons.wifi_rounded,
      'Climatisation' => Icons.ac_unit_rounded,
      'TV' => Icons.tv_rounded,
      'Douche' => Icons.shower_rounded,
      'Lit double' => Icons.bed_rounded,
      _ => Icons.check_rounded,
    };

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
