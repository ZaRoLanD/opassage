import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:opassage/core/router/app_router.dart';
import 'package:opassage/core/theme/app_theme.dart';
import 'package:opassage/core/utils/image_url.dart';
import 'package:opassage/features/home/domain/models/home_room.dart';

class RoomCard extends StatelessWidget {
  final HomeRoom room;
  final VoidCallback? onTap;

  const RoomCard({super.key, required this.room, this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap ?? () => context.push(AppRoutes.roomDetailPath(room.roomId)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Photo ─────────────────────────────
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Stack(
              children: [
                AspectRatio(
                  aspectRatio: 4 / 3,
                  child: () {
                    final url = ImageUrl.resolve(room.coverPhotoUrl);
                    debugPrint('=== PHOTO URL: $url');
                    return url != null
                        ? Image.network(
                            url,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => _placeholder(),
                            loadingBuilder: (_, child, progress) =>
                                progress == null ? child : _placeholder(),
                          )
                        : _placeholder();
                  }(),
                ),
                if (room.isExpress)
                  Positioned(
                    top: 8,
                    left: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.accent,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Text(
                        'Express',
                        style: TextStyle(
                          color: AppColors.primary,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),

          const SizedBox(height: 8),

          // ── Ville + Prix ──────────────────────
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  '${room.city}, ${room.neighborhood}',
                  style: const TextStyle(
                      color: AppColors.textSecondary, fontSize: 11),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (room.displayPrice != null)
                Flexible(
                  child: Text(
                    room.cardPriceLabel,
                    textAlign: TextAlign.right,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
            ],
          ),

          const SizedBox(height: 2),

          // ── Nom établissement ─────────────────
          Text(
            room.establishmentName,
            style: const TextStyle(
              color: AppColors.primary,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),

          const SizedBox(height: 5),
          _RatingLine(room: room),
          const SizedBox(height: 8),
          const Divider(height: 1, color: AppColors.greyLight),
        ],
      ),
    );
  }

  Widget _placeholder() {
    return Container(
      color: AppColors.primary.withValues(alpha: 0.08),
      child: Center(
        child: Icon(
          room.establishmentType == 'HOTEL' ? Icons.hotel : Icons.home_outlined,
          color: AppColors.primary.withValues(alpha: 0.3),
          size: 40,
        ),
      ),
    );
  }
}

class _RatingLine extends StatelessWidget {
  final HomeRoom room;

  const _RatingLine({required this.room});

  @override
  Widget build(BuildContext context) {
    final rating = room.averageRating ?? 0;
    return Row(
      children: [
        ...List.generate(
          5,
          (index) => Icon(
            index < rating.round() ? Icons.star : Icons.star_border,
            size: 14,
            color: AppColors.accent,
          ),
        ),
        const SizedBox(width: 4),
        Expanded(
          child: Text(
            room.reviewCount > 0
                ? '${rating.toStringAsFixed(1)} · ${room.reviewCount} commentaire${room.reviewCount > 1 ? 's' : ''}'
                : 'Aucun commentaire',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.primary,
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}
