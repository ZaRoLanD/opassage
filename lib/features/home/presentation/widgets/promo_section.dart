import 'package:flutter/material.dart';
import 'package:opassage/core/theme/app_theme.dart';
import 'package:opassage/core/utils/image_url.dart';
import 'package:opassage/core/widgets/skeleton.dart';
import 'package:opassage/features/home/domain/models/home_promotion.dart';

class PromoSection extends StatefulWidget {
  final List<HomePromotion> promotions;
  final bool isLoading;

  const PromoSection({
    super.key,
    required this.promotions,
    this.isLoading = false,
  });

  @override
  State<PromoSection> createState() => _PromoSectionState();
}

class _PromoSectionState extends State<PromoSection> {
  int _currentPage = 0;

  @override
  Widget build(BuildContext context) {
    final itemCount = widget.isLoading
        ? 2
        : widget.promotions.isEmpty
            ? 1
            : widget.promotions.length;

    return SizedBox(
      width: double.infinity,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              'Nouveautés et offres importantes',
              style: TextStyle(
                color: AppColors.primary,
                fontSize: 22,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Carousel
          SizedBox(
            height: 160,
            child: PageView.builder(
              padEnds: false,
              controller: PageController(viewportFraction: 0.9),
              itemCount: itemCount,
              onPageChanged: (index) => setState(() => _currentPage = index),
              itemBuilder: (_, index) => Padding(
                padding: const EdgeInsets.only(left: 16, right: 8),
                child: widget.isLoading
                    ? const _PromotionSkeletonCard()
                    : widget.promotions.isEmpty
                        ? const _PromotionPlaceholderCard()
                        : _PromotionCard(promotion: widget.promotions[index]),
              ),
            ),
          ),

          // Pas d'indicateur de pagination pour l'etat vide.
          if (itemCount > 1) ...[
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                itemCount,
                (index) => AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  width: _currentPage == index ? 20 : 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: _currentPage == index
                        ? AppColors.primary
                        : AppColors.greyLight,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _PromotionSkeletonCard extends StatelessWidget {
  const _PromotionSkeletonCard();

  @override
  Widget build(BuildContext context) {
    return const SkeletonBox(
      width: double.infinity,
      height: 160,
      borderRadius: BorderRadius.all(Radius.circular(16)),
    );
  }
}

class _PromotionCard extends StatelessWidget {
  final HomePromotion promotion;

  const _PromotionCard({required this.promotion});

  @override
  Widget build(BuildContext context) {
    final room = promotion.mainRoom;
    final imageUrl = ImageUrl.resolve(
      promotion.imageUrl ?? room?.coverPhotoUrl,
    );
    final badge = promotion.badgeLabel;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(16),
        image: imageUrl != null
            ? DecorationImage(
                image: NetworkImage(imageUrl),
                fit: BoxFit.cover,
                colorFilter: ColorFilter.mode(
                  AppColors.primary.withValues(alpha: 0.45),
                  BlendMode.multiply,
                ),
              )
            : null,
      ),
      child: Stack(
        children: [
          if (badge != null && badge.trim().isNotEmpty)
            Positioned(top: 12, left: 12, child: _PromoBadge(label: badge)),
          Positioned(
            left: 18,
            right: 18,
            bottom: 18,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  promotion.title,
                  style: const TextStyle(
                    color: AppColors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (room != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    '${room.establishmentName} - ${room.city}',
                    style: const TextStyle(
                      color: AppColors.accent,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PromotionPlaceholderCard extends StatelessWidget {
  const _PromotionPlaceholderCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(16),
      ),
      child: const Center(
        child: Text(
          'Aucune nouveauté disponible',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: AppColors.white,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _PromoBadge extends StatelessWidget {
  final String label;

  const _PromoBadge({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.accent,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: AppColors.primary,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
