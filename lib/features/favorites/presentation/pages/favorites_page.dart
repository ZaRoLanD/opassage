import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:opassage/core/router/app_router.dart';
import 'package:opassage/core/theme/app_theme.dart';
import 'package:opassage/core/utils/image_url.dart';
import 'package:opassage/core/widgets/app_network_image.dart';
import 'package:opassage/core/widgets/confirm_dialog.dart';
import 'package:opassage/core/widgets/menu_back_handler.dart';
import 'package:opassage/core/widgets/opasseur_header_surface.dart';
import 'package:opassage/features/favorites/presentation/providers/favorite_providers.dart';
import 'package:opassage/features/home/domain/models/home_room.dart';
import 'package:opassage/features/home/presentation/widgets/home_bottom_nav_bar.dart';

class FavoritesPage extends ConsumerStatefulWidget {
  const FavoritesPage({super.key});

  @override
  ConsumerState<FavoritesPage> createState() => _FavoritesPageState();
}

class _FavoritesPageState extends ConsumerState<FavoritesPage> {
  static const _background = Color(0xFFF8F7FC);
  final Set<String> _removedRoomIds = {};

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
    if (index == 3) return;
    if (index == 4) {
      context.go(AppRoutes.profile);
      return;
    }
  }

  Future<bool> _confirmAndRemove(
    BuildContext context,
    HomeRoom room,
  ) async {
    final confirmed = await showConfirmDialog(
      context,
      icon: Icons.delete_outline,
      title: 'Retirer ${room.establishmentName}\nde tes favoris ?',
    );
    if (!confirmed) return false;

    try {
      await ref.read(favoriteRepositoryProvider).removeFavorite(room.roomId);
      return true;
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Impossible de retirer ce favori'),
          ),
        );
      }
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final favoritesAsync = ref.watch(favoritesListProvider);

    return MenuBackHandler(
      child: Scaffold(
        backgroundColor: _background,
        body: SafeArea(
          child: Stack(
            children: [
              RefreshIndicator(
                color: AppColors.primary,
                onRefresh: () async {
                  ref.invalidate(favoritesListProvider);
                  await ref.read(favoritesListProvider.future);
                  if (mounted) {
                    setState(_removedRoomIds.clear);
                  }
                },
                child: CustomScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  slivers: [
                    SliverToBoxAdapter(
                      child: OpasseurHeaderSurface(
                        topSpacing: 24,
                        bottomSpacing: 22,
                        child: _FavoritesHeader(
                          onBack: () => context.goBack(AppRoutes.profile),
                        ),
                      ),
                    ),
                    favoritesAsync.when(
                      loading: () => const SliverToBoxAdapter(
                        child: Padding(
                          padding: EdgeInsets.only(top: 60),
                          child: Center(
                            child: CircularProgressIndicator(
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      ),
                      error: (_, __) => SliverToBoxAdapter(
                        child: _FavoritesMessage(
                          icon: Icons.cloud_off_outlined,
                          title: 'Favoris indisponibles',
                          subtitle: 'Impossible de charger vos favoris.',
                          onRetry: () => ref.invalidate(favoritesListProvider),
                        ),
                      ),
                      data: (rooms) {
                        final visibleRooms = rooms
                            .where(
                              (room) => !_removedRoomIds.contains(room.roomId),
                            )
                            .toList(growable: false);
                        if (visibleRooms.isEmpty) {
                          return const SliverToBoxAdapter(
                            child: _FavoritesMessage(
                              icon: Icons.favorite_border,
                              title: 'Aucun favori',
                              subtitle: 'Les chambres que tu ajoutes en favori '
                                  'apparaîtront ici.',
                            ),
                          );
                        }

                        return SliverPadding(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          sliver: SliverList.separated(
                            itemCount: visibleRooms.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: 18),
                            itemBuilder: (_, index) {
                              final room = visibleRooms[index];
                              return Dismissible(
                                key: ValueKey(room.roomId),
                                direction: DismissDirection.endToStart,
                                background: const _DeleteSwipeBackground(),
                                confirmDismiss: (_) =>
                                    _confirmAndRemove(context, room),
                                onDismissed: (_) {
                                  setState(
                                    () => _removedRoomIds.add(room.roomId),
                                  );
                                  ref.invalidate(
                                    isFavoriteProvider(room.roomId),
                                  );
                                },
                                child: _FavoriteCard(room: room),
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
                  currentIndex: 3,
                  onTap: (index) => _handleBottomNavTap(context, index),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Header ─────────────────────────────────────────

class _FavoritesHeader extends StatelessWidget {
  final VoidCallback onBack;

  const _FavoritesHeader({required this.onBack});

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
              onPressed: onBack,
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
            'Mes favoris',
            style: TextStyle(
              color: AppColors.primary,
              fontSize: 23,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Carte favori ────────────────────────────────────

class _FavoriteCard extends StatelessWidget {
  final HomeRoom room;

  const _FavoriteCard({required this.room});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => context.push(AppRoutes.roomDetailPath(room.roomId)),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFECE9F4)),
        ),
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Photo + badge favori ─────────────
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: AspectRatio(
                aspectRatio: 16 / 10,
                child: Stack(
                  children: [
                    Positioned.fill(child: _photo(context)),
                    Positioned(
                      top: 10,
                      right: 10,
                      child: Container(
                        width: 34,
                        height: 34,
                        decoration: const BoxDecoration(
                          color: AppColors.accent,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.favorite,
                          color: AppColors.primary,
                          size: 18,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),

            // ── Nom + prix ────────────────────────
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    room.establishmentName,
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                if (room.weekdayPrice != null)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        room.weekdayPriceLabel,
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      Text(
                        room.durationLabel,
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
            const SizedBox(height: 6),

            // ── Localisation + Détails ────────────
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${room.city}, ${room.neighborhood}',
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: const [
                    Text(
                      'Détails',
                      style: TextStyle(
                        color: AppColors.primary,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Icon(Icons.chevron_right,
                        color: AppColors.primary, size: 18),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _photo(BuildContext context) {
    final url = ImageUrl.resolve(room.coverPhotoUrl);
    if (url == null) {
      return Container(
        color: AppColors.primary.withValues(alpha: 0.08),
        child: Center(
          child: Icon(
            room.establishmentType == 'HOTEL'
                ? Icons.hotel
                : Icons.home_outlined,
            color: AppColors.primary.withValues(alpha: 0.3),
            size: 40,
          ),
        ),
      );
    }
    return AppNetworkImage(
      imageUrl: url,
      fallback: Container(
        color: AppColors.primary.withValues(alpha: 0.08),
      ),
    );
  }
}

class _DeleteSwipeBackground extends StatelessWidget {
  const _DeleteSwipeBackground();

  @override
  Widget build(BuildContext context) {
    return Container(
      alignment: Alignment.centerRight,
      padding: const EdgeInsets.only(right: 24),
      decoration: BoxDecoration(
        color: const Color(0xFFE90B2F),
        borderRadius: BorderRadius.circular(18),
      ),
      child: const Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.delete_outline, color: AppColors.white, size: 30),
          SizedBox(height: 4),
          Text(
            'Supprimer',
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

// ── État vide / erreur ──────────────────────────────

class _FavoritesMessage extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onRetry;

  const _FavoritesMessage({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(32, 60, 32, 0),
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
