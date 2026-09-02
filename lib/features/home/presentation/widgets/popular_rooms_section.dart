import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:opassage/core/theme/app_theme.dart';
import 'package:opassage/core/widgets/skeleton.dart';
import 'package:opassage/features/home/domain/models/home_room.dart';
import 'package:opassage/features/home/presentation/widgets/room_card.dart';
import 'package:opassage/features/sponsorship/domain/models/active_sponsorship.dart';
import 'package:opassage/features/sponsorship/presentation/providers/sponsorship_providers.dart';

class PopularRoomsSection extends ConsumerWidget {
  const PopularRoomsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sponsorshipsAsync = ref.watch(activeSponsorshipsProvider);

    return SizedBox(
      width: double.infinity,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              'Les plus accueillants',
              style: TextStyle(
                color: AppColors.primary,
                fontSize: 22,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: 12),
          _buildContent(context, ref, sponsorshipsAsync),
        ],
      ),
    );
  }

  Widget _buildContent(
    BuildContext context,
    WidgetRef ref,
    AsyncValue<List<ActiveSponsorship>> sponsorshipsAsync,
  ) {
    return sponsorshipsAsync.when(
      loading: () => const _PopularRoomsSkeleton(),
      error: (_, __) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const Text(
              'Impossible de charger les chambres.',
              style: TextStyle(color: AppColors.textSecondary),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: () => ref.invalidate(activeSponsorshipsProvider),
              child: const Text('Reessayer'),
            ),
          ],
        ),
      ),
      data: (sponsorships) {
        if (sponsorships.isEmpty) {
          return const Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'Aucune chambre disponible.',
              style: TextStyle(color: AppColors.textSecondary),
              textAlign: TextAlign.center,
            ),
          );
        }

        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 16,
              mainAxisExtent: 260,
            ),
            itemCount: sponsorships.length,
            itemBuilder: (_, index) =>
                RoomCard(room: _toHomeRoom(sponsorships[index])),
          ),
        );
      },
    );
  }

  HomeRoom _toHomeRoom(ActiveSponsorship sponsorship) {
    return HomeRoom(
      roomId: sponsorship.roomId,
      roomName: sponsorship.roomName,
      establishmentId: sponsorship.establishmentId,
      establishmentName: sponsorship.establishmentName,
      establishmentType: sponsorship.establishmentType,
      city: sponsorship.city,
      neighborhood: sponsorship.neighborhood,
      coverPhotoUrl: sponsorship.roomCoverPhotoUrl,
      pricingType: sponsorship.pricingType,
      durationValue: sponsorship.durationValue,
      startTime: sponsorship.startTime,
      endTime: sponsorship.endTime,
      weekdayPrice: sponsorship.weekdayPrice,
      averageRating: sponsorship.averageRating,
      reviewCount: sponsorship.reviewCount,
    );
  }
}

class _PopularRoomsSkeleton extends StatelessWidget {
  const _PopularRoomsSkeleton();

  @override
  Widget build(BuildContext context) {
    final cardWidth = (MediaQuery.sizeOf(context).width * 0.62)
        .clamp(190.0, 250.0)
        .toDouble();
    return SizedBox(
      height: 250,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        scrollDirection: Axis.horizontal,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: 3,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (_, __) => SizedBox(
          width: cardWidth,
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SkeletonBox(width: double.infinity, height: 145),
              SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(child: SkeletonLine(widthFactor: 0.72)),
                  SizedBox(width: 12),
                  SkeletonBox(width: 72, height: 14),
                ],
              ),
              SizedBox(height: 9),
              SkeletonLine(widthFactor: 0.8, height: 17),
              SizedBox(height: 9),
              SkeletonLine(widthFactor: 0.65, height: 13),
            ],
          ),
        ),
      ),
    );
  }
}
