import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:opassage/core/api/dio_provider.dart';
import 'package:opassage/core/router/app_router.dart';
import 'package:opassage/shared/models/user_role.dart';
import 'package:opassage/core/theme/app_theme.dart';
import 'package:opassage/features/favorites/presentation/providers/favorite_providers.dart';
import 'package:opassage/features/profile/premium_subscriptions_provider.dart';
import 'package:opassage/features/room/domain/models/room_detail.dart';
import 'package:opassage/features/room/presentation/providers/room_detail_provider.dart';
import 'package:opassage/features/reviews/domain/models/review.dart';
import 'package:opassage/features/reviews/presentation/providers/review_providers.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

class RoomDetailPage extends ConsumerStatefulWidget {
  final String roomId;
  final bool hostView;
  final List<String> pricingTypes;

  const RoomDetailPage({
    super.key,
    required this.roomId,
    this.hostView = false,
    this.pricingTypes = const [],
  });

  @override
  ConsumerState<RoomDetailPage> createState() => _RoomDetailPageState();
}

class _RoomDetailPageState extends ConsumerState<RoomDetailPage> {
  int _currentPhoto = 0;
  final _pageController = PageController();
  bool? _favoriteOverride;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _toggleFavorite(bool current) async {
    setState(() => _favoriteOverride = !current);
    try {
      final repository = ref.read(favoriteRepositoryProvider);
      if (current) {
        await repository.removeFavorite(widget.roomId);
      } else {
        await repository.addFavorite(widget.roomId);
      }
      ref.invalidate(isFavoriteProvider(widget.roomId));
      ref.invalidate(favoritesListProvider);
    } catch (_) {
      if (!mounted) return;
      setState(() => _favoriteOverride = current);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Impossible de mettre à jour vos favoris')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final asyncRoom = ref.watch(roomDetailProvider(widget.roomId));
    final isFavorite = widget.hostView
        ? false
        : _favoriteOverride ??
            ref.watch(isFavoriteProvider(widget.roomId)).value ??
            false;

    return Scaffold(
      backgroundColor: AppColors.white,
      body: asyncRoom.when(
        loading: () => const _LoadingView(),
        error: (e, _) => _ErrorView(
          onRetry: () => ref.refresh(roomDetailProvider(widget.roomId)),
          hostView: widget.hostView,
          fallbackRoute: widget.hostView
              ? AppRoutes.hoteRooms
              : homeRouteFor(
                  ref.read(sessionManagerProvider).currentUser,
                ),
        ),
        data: (room) => _RoomContent(
          room: room,
          currentPhoto: _currentPhoto,
          pageController: _pageController,
          isFavorite: isFavorite,
          onToggleFavorite: () => _toggleFavorite(isFavorite),
          onPhotoChanged: (i) => setState(() => _currentPhoto = i),
          onReserve: () => context.push(AppRoutes.booking, extra: room),
          hostView: widget.hostView,
          pricingTypes: widget.pricingTypes,
          // Un hôte consulte ses propres chambres : le bouton
          // Réserver (parcours opasseur) n'a pas de sens pour lui.
          showReserve: !widget.hostView &&
              !(ref
                      .read(sessionManagerProvider)
                      .currentUser
                      ?.roles
                      .contains(UserRole.hote) ??
                  false),
        ),
      ),
    );
  }
}

class _RoomContent extends StatelessWidget {
  final RoomDetail room;
  final int currentPhoto;
  final PageController pageController;
  final bool isFavorite;
  final VoidCallback onToggleFavorite;
  final ValueChanged<int> onPhotoChanged;
  final VoidCallback onReserve;
  final bool showReserve;
  final bool hostView;
  final List<String> pricingTypes;

  const _RoomContent({
    required this.room,
    required this.currentPhoto,
    required this.pageController,
    required this.isFavorite,
    required this.onToggleFavorite,
    required this.onPhotoChanged,
    required this.onReserve,
    this.showReserve = true,
    this.hostView = false,
    this.pricingTypes = const [],
  });

  @override
  Widget build(BuildContext context) {
    final visiblePricings = room.pricingsForTypes(pricingTypes);
    return Stack(
      children: [
        CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: _PhotoCarousel(
                room: room,
                currentPhoto: currentPhoto,
                pageController: pageController,
                isFavorite: isFavorite,
                onToggleFavorite: onToggleFavorite,
                onPhotoChanged: onPhotoChanged,
                hostView: hostView,
              ),
            ),
            SliverToBoxAdapter(child: _InfoSection(room: room)),
            if (room.features.isNotEmpty)
              SliverToBoxAdapter(child: _FeatureChips(features: room.features)),
            SliverToBoxAdapter(child: _PolicySection(room: room)),
            SliverToBoxAdapter(
              child: _EstablishmentDescriptionSection(room: room),
            ),
            SliverToBoxAdapter(
              child: _AccommodationDescriptionSection(room: room),
            ),
            SliverToBoxAdapter(
              child: _ReviewsSection(
                establishmentId: room.establishmentId,
              ),
            ),
            SliverToBoxAdapter(child: _LocationSection(room: room)),
            if (visiblePricings.isNotEmpty)
              SliverToBoxAdapter(
                child: _PricingSection(pricings: visiblePricings),
              ),
            SliverToBoxAdapter(child: SizedBox(height: showReserve ? 104 : 24)),
          ],
        ),
        if (showReserve)
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: _ReserveButton(onTap: onReserve),
          ),
      ],
    );
  }
}

class _PhotoCarousel extends ConsumerWidget {
  final RoomDetail room;
  final int currentPhoto;
  final PageController pageController;
  final bool isFavorite;
  final VoidCallback onToggleFavorite;
  final ValueChanged<int> onPhotoChanged;
  final bool hostView;

  const _PhotoCarousel({
    required this.room,
    required this.currentPhoto,
    required this.pageController,
    required this.isFavorite,
    required this.onToggleFavorite,
    required this.onPhotoChanged,
    this.hostView = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final photos = room.sortedPhotos;
    final topPadding = MediaQuery.of(context).padding.top;

    return Stack(
      children: [
        SizedBox(
          height: 284,
          child: photos.isEmpty
              ? const _PhotoPlaceholder()
              : PageView.builder(
                  controller: pageController,
                  onPageChanged: onPhotoChanged,
                  itemCount: photos.length,
                  itemBuilder: (_, i) => Image.network(
                    photos[i].photoUrl,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => const _PhotoPlaceholder(),
                  ),
                ),
        ),
        Positioned(
          top: topPadding + 8,
          left: 16,
          child: _CircleButton(
            icon: Icons.arrow_back,
            onTap: () => context.goBack(
              hostView
                  ? AppRoutes.hoteRooms
                  : homeRouteFor(
                      ref.read(sessionManagerProvider).currentUser,
                    ),
            ),
          ),
        ),
        Positioned(
          top: topPadding + 10,
          left: 70,
          right: 70,
          child: Center(
            child: Text(
              hostView ? 'Détails de la chambre' : 'Résultat de recherche',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: Colors.white,
                fontSize: 17,
                fontWeight: FontWeight.w800,
                shadows: [Shadow(color: Colors.black54, blurRadius: 7)],
              ),
            ),
          ),
        ),
        if (hostView)
          Positioned(
            top: topPadding + 8,
            right: 16,
            child: _CircleButton(
              icon: Icons.edit_outlined,
              onTap: () => context.push(AppRoutes.hoteEditRoomPath(room.id)),
            ),
          )
        else
          Positioned(
            top: topPadding + 8,
            right: 16,
            child: _CircleButton(
              icon: isFavorite ? Icons.favorite : Icons.favorite_border,
              color: isFavorite ? AppColors.accent : AppColors.white,
              onTap: onToggleFavorite,
            ),
          ),
        if (room.isExpress)
          Positioned(
            top: topPadding + 52,
            left: 16,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
              decoration: BoxDecoration(
                color: AppColors.accent,
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Text(
                'Express',
                style: TextStyle(
                  color: AppColors.primary,
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ),
        if (photos.length > 1)
          Positioned(
            bottom: 14,
            left: 0,
            right: 0,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(photos.length, (i) {
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  width: i == currentPhoto ? 18 : 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: i == currentPhoto
                        ? AppColors.accent
                        : Colors.white.withValues(alpha: 0.65),
                    borderRadius: BorderRadius.circular(4),
                  ),
                );
              }),
            ),
          ),
      ],
    );
  }
}

class _CircleButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final Color color;

  const _CircleButton({
    required this.icon,
    required this.onTap,
    this.color = AppColors.white,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black.withValues(alpha: 0.38),
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 40,
          height: 40,
          child: Center(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 320),
              switchInCurve: Curves.elasticOut,
              switchOutCurve: Curves.easeIn,
              transitionBuilder: (child, animation) {
                return ScaleTransition(
                  scale: animation,
                  child: FadeTransition(opacity: animation, child: child),
                );
              },
              child: Icon(
                icon,
                key: ValueKey(icon),
                color: color,
                size: 22,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PhotoPlaceholder extends StatelessWidget {
  const _PhotoPlaceholder();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.primary.withValues(alpha: 0.1),
      child: Center(
        child: Icon(
          Icons.home_work_outlined,
          size: 64,
          color: AppColors.primary.withValues(alpha: 0.35),
        ),
      ),
    );
  }
}

class _InfoSection extends StatelessWidget {
  final RoomDetail room;

  const _InfoSection({required this.room});

  @override
  Widget build(BuildContext context) {
    final location = room.locationLabel;
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Text(
                  room.establishmentName ?? room.name,
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                    color: AppColors.primary,
                  ),
                ),
              ),
              if (location.isNotEmpty) ...[
                const SizedBox(width: 12),
                Flexible(
                  child: Text(
                    location,
                    textAlign: TextAlign.right,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 6),
          Text(
            room.name,
            style: const TextStyle(
              fontSize: 17,
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _FeatureChips extends StatelessWidget {
  final List<RoomFeature> features;

  const _FeatureChips({required this.features});

  static const _chipIcons = <String, IconData>{
    'taille tv': Icons.tv,
    'television': Icons.tv,
    'tv cable': Icons.live_tv_outlined,
    'satellite': Icons.live_tv_outlined,
    'lecteur dvd': Icons.movie_outlined,
    'ecteur dvd': Icons.movie_outlined,
    'netflix': Icons.connected_tv_outlined,
    'streaming': Icons.connected_tv_outlined,
    'hifi': Icons.speaker_outlined,
    'enceinte': Icons.speaker_outlined,
    'bluetooth': Icons.speaker_outlined,
    'taille de lit': Icons.bed_outlined,
    'type de lit': Icons.bed_outlined,
    'nombre de lits': Icons.bed_outlined,
    'linge de lit': Icons.bed_outlined,
    'taille lit': Icons.bed_outlined,
    'lit': Icons.bed_outlined,
    'oreiller': Icons.hotel_outlined,
    'couverture': Icons.bed_outlined,
    'drap': Icons.bed_outlined,
    'drapl': Icons.bed_outlined,
    'armoire': Icons.checkroom_outlined,
    'dressing': Icons.checkroom_outlined,
    'coffre': Icons.lock_outline,
    'salle de bain privee': Icons.bathtub_outlined,
    'salle de bain partagee': Icons.bathtub_outlined,
    'salle de bain': Icons.bathtub_outlined,
    'eau chaude': Icons.hot_tub_outlined,
    'baignoire': Icons.bathtub_outlined,
    'douche': Icons.shower_outlined,
    'seche cheveux': Icons.air_outlined,
    'toilette': Icons.inventory_2_outlined,
    'clim': Icons.ac_unit,
    'ventilateur': Icons.air_outlined,
    'chauffage': Icons.device_thermostat_outlined,
    'moustiquaire': Icons.pest_control_outlined,
    'wifi': Icons.wifi,
    'cable reseau': Icons.settings_ethernet,
    'reseau': Icons.settings_ethernet,
    'chaise de bureau': Icons.chair_outlined,
    'chaise': Icons.chair_outlined,
    'bureau de travail': Icons.business_center_outlined,
    'bureau': Icons.business_center_outlined,
    'prise usb': Icons.usb,
    'usb': Icons.usb,
    'prises electriques': Icons.electrical_services_outlined,
    'prise electrique': Icons.electrical_services_outlined,
    'onduleur': Icons.electric_bolt_outlined,
    'groupe electrogene': Icons.electrical_services_outlined,
    'panneau solaire': Icons.wb_sunny_outlined,
    'eau courante': Icons.water_drop_outlined,
    'eau potable': Icons.local_drink_outlined,
    'eaupotable': Icons.local_drink_outlined,
    'citerne': Icons.water_drop_outlined,
    'reception': Icons.support_agent_outlined,
    'menage': Icons.cleaning_services_outlined,
    'blanchisserie': Icons.local_laundry_service_outlined,
    'taxi': Icons.local_taxi_outlined,
    'navette': Icons.airport_shuttle_outlined,
    'conciergerie': Icons.room_service_outlined,
    'baby sitting': Icons.child_care_outlined,
    'baby-sitting': Icons.child_care_outlined,
    'salle de reunion': Icons.meeting_room_outlined,
    'piscine': Icons.pool,
    'type de piscine': Icons.pool,
    'salle de sport': Icons.fitness_center,
    'terrain de sport': Icons.sports_soccer,
    'terrainde sport': Icons.sports_soccer,
    'espace detente': Icons.spa_outlined,
    'salon': Icons.weekend_outlined,
    'jardin': Icons.park_outlined,
    'espace vert': Icons.park_outlined,
    'terrasse': Icons.balcony_outlined,
    'balcon': Icons.balcony_outlined,
    'parking securise': Icons.local_parking,
    'parking gratuit': Icons.local_parking,
    'parking payant': Icons.local_parking,
    'parking': Icons.local_parking,
    'acces pmr': Icons.accessible_outlined,
    'mobilite reduite': Icons.accessible_outlined,
    'ascenseur': Icons.elevator_outlined,
    'portail electrique': Icons.electric_bolt_outlined,
    'gardien': Icons.security_outlined,
    'camera': Icons.videocam_outlined,
    'surveillance': Icons.videocam_outlined,
    'porte blindee': Icons.door_front_door_outlined,
    'serrure a code': Icons.lock_outline,
    'interphone': Icons.settings_input_component,
    'alarme incendie': Icons.local_fire_department_outlined,
    'extincteur': Icons.fire_extinguisher,
    'vue sur la mer': Icons.beach_access_outlined,
    'vu sur la mer': Icons.beach_access_outlined,
    'dejeuner': Icons.restaurant_outlined,
    'petit dejeuner': Icons.free_breakfast_outlined,
    'ptit dej': Icons.free_breakfast_outlined,
    'repas': Icons.restaurant_outlined,
    'bar': Icons.local_bar_outlined,
    'restaurant': Icons.restaurant_outlined,
    'service en chambre': Icons.room_service_outlined,
    'cuisine equipee': Icons.kitchen_outlined,
    'cuisine': Icons.kitchen_outlined,
    'kitchenette': Icons.kitchen_outlined,
    'refrigerateur': Icons.kitchen_outlined,
    'micro ondes': Icons.microwave_outlined,
    'micro-ondes': Icons.microwave_outlined,
    'bouilloire': Icons.local_cafe_outlined,
    'machine a cafe': Icons.coffee_outlined,
    'ustensiles': Icons.flatware_outlined,
    'chambre': Icons.bed_outlined,
    'jacuzzi': Icons.hot_tub_outlined,
    'tv': Icons.tv,
  };

  static String _normalizeFeatureName(String value) {
    return value
        .toLowerCase()
        .replaceAll(RegExp(r'[àáâãäå]'), 'a')
        .replaceAll(RegExp(r'[ç]'), 'c')
        .replaceAll(RegExp(r'[èéêë]'), 'e')
        .replaceAll(RegExp(r'[ìíîï]'), 'i')
        .replaceAll(RegExp(r'[ñ]'), 'n')
        .replaceAll(RegExp(r'[òóôõö]'), 'o')
        .replaceAll(RegExp(r'[ùúûü]'), 'u')
        .replaceAll(RegExp(r'[ýÿ]'), 'y')
        .replaceAll(RegExp(r'[^a-z0-9]+'), ' ')
        .trim();
  }

  IconData _iconFor(String name) {
    final normalized = _normalizeFeatureName(name);
    for (final entry in _chipIcons.entries) {
      if (normalized.contains(entry.key)) return entry.value;
    }
    return Icons.check_circle_outline;
  }

  @override
  Widget build(BuildContext context) {
    final visible = features.take(8).toList();
    final firstLineCount = (visible.length / 2).ceil();
    final lines = [
      visible.take(firstLineCount).toList(),
      visible.skip(firstLineCount).toList(),
    ].where((line) => line.isNotEmpty).toList();

    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: lines
            .map(
              (line) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: line.map((f) {
                    return Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(_iconFor(f.featureName),
                              size: 15, color: AppColors.accent),
                          const SizedBox(width: 6),
                          Text(
                            f.chipLabel,
                            style: const TextStyle(
                              color: AppColors.accent,
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ),
            )
            .toList(),
      ),
    );
  }
}

class _PolicySection extends StatelessWidget {
  final RoomDetail room;

  const _PolicySection({required this.room});

  @override
  Widget build(BuildContext context) {
    return _SectionCard(
      margin: const EdgeInsets.fromLTRB(18, 12, 18, 0),
      child: Row(
        children: [
          Expanded(
            child: _MetricTile(
              title: 'Politique d’accès',
              subtitle: 'Accès: ${room.accessLabel}\n'
                  'Annulation: selon le tarif choisi',
              icon: Icons.policy_outlined,
            ),
          ),
          Expanded(
            child: _MetricTile(
              title: 'Service client',
              subtitle: '24H/24 - 7J/7',
              icon: Icons.support_agent,
            ),
          ),
          Expanded(
            child: _MetricTile(
              title: 'Capacité',
              subtitle:
                  '${room.capacity} personne${room.capacity > 1 ? 's' : ''}',
              icon: Icons.group_outlined,
            ),
          ),
          if (room.establishmentType == 'RESIDENCE_MEUBLEE' &&
              room.numberOfPieces != null) ...[
            const SizedBox(width: 10),
            Expanded(
              child: _MetricTile(
                title: 'Pièces',
                subtitle:
                    '${room.numberOfPieces} pièce${room.numberOfPieces! > 1 ? 's' : ''}',
                icon: Icons.meeting_room_outlined,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;

  const _MetricTile({
    required this.title,
    required this.subtitle,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Column(
        children: [
          Icon(icon, color: AppColors.primary, size: 28),
          const SizedBox(height: 8),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.primary,
              fontSize: 16,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _EstablishmentDescriptionSection extends StatelessWidget {
  final RoomDetail room;

  const _EstablishmentDescriptionSection({required this.room});

  @override
  Widget build(BuildContext context) {
    final grouped = room.establishmentFeaturesByCategory;

    return _SectionCard(
      margin: const EdgeInsets.fromLTRB(18, 14, 18, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _SectionTitle('Détails et description établissement'),
          if (room.establishmentDescription != null &&
              room.establishmentDescription!.trim().isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              room.establishmentDescription!,
              style: const TextStyle(
                fontSize: 15,
                color: AppColors.textPrimary,
                height: 1.45,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          if (grouped.isNotEmpty) ...[
            const SizedBox(height: 16),
            const Text(
              'Équipements de l’établissement',
              style: TextStyle(
                color: AppColors.primary,
                fontSize: 17,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 10),
            _ExpandableFeatureGroups(grouped: grouped),
          ],
          if ((room.establishmentDescription == null ||
                  room.establishmentDescription!.trim().isEmpty) &&
              grouped.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 10),
              child: Text(
                'Aucune information supplémentaire sur l’établissement.',
                style: TextStyle(color: AppColors.textSecondary),
              ),
            ),
        ],
      ),
    );
  }
}

class _AccommodationDescriptionSection extends StatelessWidget {
  final RoomDetail room;

  const _AccommodationDescriptionSection({required this.room});

  @override
  Widget build(BuildContext context) {
    final grouped = room.featuresByCategory;
    return _SectionCard(
      margin: const EdgeInsets.fromLTRB(18, 14, 18, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _SectionTitle('Détails et description hébergement'),
          if (room.description != null && room.description!.trim().isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(
                room.description!,
                style: const TextStyle(
                  fontSize: 15,
                  color: AppColors.textPrimary,
                  height: 1.45,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          if (grouped.isNotEmpty) ...[
            const SizedBox(height: 16),
            const Text(
              'Équipements de la chambre',
              style: TextStyle(
                color: AppColors.primary,
                fontSize: 17,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 10),
            _ExpandableFeatureGroups(grouped: grouped),
          ],
          if ((room.description == null || room.description!.trim().isEmpty) &&
              grouped.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 10),
              child: Text(
                'Aucune information supplémentaire sur cet hébergement.',
                style: TextStyle(color: AppColors.textSecondary),
              ),
            ),
        ],
      ),
    );
  }
}

class _ReviewsSection extends ConsumerWidget {
  final String establishmentId;

  const _ReviewsSection({required this.establishmentId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reviews = ref.watch(establishmentReviewsProvider(establishmentId));
    return _SectionCard(
      margin: const EdgeInsets.fromLTRB(18, 14, 18, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _SectionTitle('Avis et commentaires'),
          const SizedBox(height: 12),
          reviews.when(
            loading: () => const Center(
              child: Padding(
                padding: EdgeInsets.all(12),
                child: CircularProgressIndicator(color: AppColors.primary),
              ),
            ),
            error: (_, __) => TextButton.icon(
              onPressed: () =>
                  ref.invalidate(establishmentReviewsProvider(establishmentId)),
              icon: const Icon(Icons.refresh),
              label: const Text('Recharger les avis'),
            ),
            data: (items) {
              if (items.isEmpty) {
                return const Text(
                  'Aucun avis pour cet établissement pour le moment.',
                  style: TextStyle(color: AppColors.textSecondary),
                );
              }
              final average =
                  items.map((review) => review.rating).reduce((a, b) => a + b) /
                      items.length;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _ReviewSummary(average: average, count: items.length),
                  const SizedBox(height: 12),
                  ...items.take(2).map(_ReviewCard.new),
                  if (items.length > 2)
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton(
                        onPressed: () => _showAllReviews(context, items),
                        child: Text('Voir les ${items.length} avis'),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  void _showAllReviews(BuildContext context, List<Review> reviews) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.75,
        minChildSize: 0.45,
        maxChildSize: 0.95,
        builder: (_, controller) => ListView(
          controller: controller,
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
          children: [
            const _SectionTitle('Tous les avis'),
            const SizedBox(height: 16),
            ...reviews.map(_ReviewCard.new),
          ],
        ),
      ),
    );
  }
}

class _ReviewSummary extends StatelessWidget {
  final double average;
  final int count;

  const _ReviewSummary({required this.average, required this.count});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Icon(Icons.star, color: AppColors.accent, size: 24),
        const SizedBox(width: 6),
        Text(
          average.toStringAsFixed(1),
          style: const TextStyle(
            color: AppColors.primary,
            fontSize: 18,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(width: 6),
        Text(
          '· $count commentaire${count > 1 ? 's' : ''}',
          style: const TextStyle(
            color: AppColors.primary,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _ReviewCard extends StatelessWidget {
  final Review review;

  const _ReviewCard(this.review);

  @override
  Widget build(BuildContext context) {
    final date = review.createdAt;
    final visibleTags = review.tags
        .map((tag) => reviewTagLabels[tag] ?? tag)
        .take(3)
        .join(' · ');
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.greyLight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  review.reviewerFirstName?.trim().isNotEmpty == true
                      ? review.reviewerFirstName!
                      : 'Voyageur O’Passage',
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              Text(
                '${date.day.toString().padLeft(2, '0')}/'
                '${date.month.toString().padLeft(2, '0')}/${date.year}',
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 11,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: List.generate(
              5,
              (index) => Icon(
                index < review.rating ? Icons.star : Icons.star_border,
                color: AppColors.accent,
                size: 17,
              ),
            ),
          ),
          if (review.comment?.trim().isNotEmpty == true) ...[
            const SizedBox(height: 8),
            Text(
              review.comment!,
              style: const TextStyle(
                color: AppColors.textPrimary,
                height: 1.35,
              ),
            ),
          ],
          if (visibleTags.isNotEmpty) ...[
            const SizedBox(height: 7),
            Text(
              visibleTags,
              style: const TextStyle(
                color: AppColors.primary,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _FeatureCategory extends StatelessWidget {
  final String category;
  final List<RoomFeature> features;

  const _FeatureCategory({
    required this.category,
    required this.features,
  });

  @override
  Widget build(BuildContext context) {
    final labelsByFeature = <String, List<String>>{};
    for (final feature in features) {
      final values = labelsByFeature.putIfAbsent(
        feature.featureName,
        () => <String>[],
      );
      final option = feature.featureOptionValue?.trim();
      final custom = feature.customValue?.trim();
      if (option != null && option.isNotEmpty) {
        values.add(option);
      } else if (custom != null && custom.isNotEmpty) {
        values.add(custom);
      }
    }
    final labels = labelsByFeature.entries.map((entry) {
      final values = entry.value.toSet().toList(growable: false);
      return values.isEmpty ? entry.key : '${entry.key} : ${values.join(', ')}';
    }).toList(growable: false);

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            category,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w900,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 8),
          _TwoColumnList(labels: labels),
        ],
      ),
    );
  }
}

class _ExpandableFeatureGroups extends StatefulWidget {
  static const collapsedItemCount = 6;

  final Map<String, List<RoomFeature>> grouped;

  const _ExpandableFeatureGroups({required this.grouped});

  @override
  State<_ExpandableFeatureGroups> createState() =>
      _ExpandableFeatureGroupsState();
}

class _ExpandableFeatureGroupsState extends State<_ExpandableFeatureGroups> {
  bool _expanded = false;

  int get _totalItemCount => widget.grouped.values.fold<int>(
        0,
        (total, features) =>
            total +
            features.map((feature) => feature.featureName).toSet().length,
      );

  Map<String, List<RoomFeature>> get _visibleGroups {
    if (_expanded ||
        _totalItemCount <= _ExpandableFeatureGroups.collapsedItemCount) {
      return widget.grouped;
    }

    var remaining = _ExpandableFeatureGroups.collapsedItemCount;
    final visible = <String, List<RoomFeature>>{};

    for (final entry in widget.grouped.entries) {
      if (remaining == 0) break;

      final visibleNames = <String>{};
      for (final feature in entry.value) {
        if (visibleNames.contains(feature.featureName)) continue;
        if (remaining == 0) break;
        visibleNames.add(feature.featureName);
        remaining--;
      }

      if (visibleNames.isNotEmpty) {
        visible[entry.key] = entry.value
            .where((feature) => visibleNames.contains(feature.featureName))
            .toList(growable: false);
      }
    }

    return visible;
  }

  @override
  Widget build(BuildContext context) {
    final canExpand =
        _totalItemCount > _ExpandableFeatureGroups.collapsedItemCount;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AnimatedSize(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeInOut,
          alignment: Alignment.topCenter,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: _visibleGroups.entries
                .map(
                  (entry) => _FeatureCategory(
                    category: entry.key,
                    features: entry.value,
                  ),
                )
                .toList(growable: false),
          ),
        ),
        if (canExpand)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => setState(() => _expanded = !_expanded),
              icon: Icon(
                _expanded ? Icons.expand_less : Icons.expand_more,
                color: AppColors.primary,
              ),
              label: Text(_expanded ? 'Voir moins' : 'Voir plus'),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.primary,
                padding: EdgeInsets.zero,
                textStyle: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _TwoColumnList extends StatelessWidget {
  final List<String> labels;

  const _TwoColumnList({required this.labels});

  @override
  Widget build(BuildContext context) {
    final rows = (labels.length / 2).ceil();
    return Column(
      children: List.generate(rows, (row) {
        final left = labels[row * 2];
        final right = row * 2 + 1 < labels.length ? labels[row * 2 + 1] : null;
        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(
            children: [
              Expanded(child: _FeatureText(label: left)),
              const SizedBox(width: 12),
              Expanded(
                child: right == null
                    ? const SizedBox.shrink()
                    : _FeatureText(label: right),
              ),
            ],
          ),
        );
      }),
    );
  }
}

class _FeatureText extends StatelessWidget {
  final String label;

  const _FeatureText({required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.check_box, size: 17, color: AppColors.primary),
        const SizedBox(width: 7),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 15,
              color: AppColors.primary,
              fontWeight: FontWeight.w500,
              height: 1.25,
            ),
          ),
        ),
      ],
    );
  }
}

class _LocationSection extends StatelessWidget {
  final RoomDetail room;

  const _LocationSection({required this.room});

  @override
  Widget build(BuildContext context) {
    final hasCoordinates = room.latitude != null && room.longitude != null;
    final point = hasCoordinates
        ? LatLng(room.latitude!, room.longitude!)
        : const LatLng(5.3599517, -4.0082563);

    return _SectionCard(
      margin: const EdgeInsets.fromLTRB(18, 14, 18, 0),
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 16, 16, 10),
            child: _SectionTitle('Emplacement'),
          ),
          ClipRRect(
            borderRadius: const BorderRadius.only(
              bottomLeft: Radius.circular(8),
              bottomRight: Radius.circular(8),
            ),
            child: SizedBox(
              height: 170,
              child: Stack(
                children: [
                  FlutterMap(
                    options: MapOptions(
                      initialCenter: point,
                      initialZoom: hasCoordinates ? 15 : 11,
                      interactionOptions: const InteractionOptions(
                        flags: InteractiveFlag.none,
                      ),
                    ),
                    children: [
                      TileLayer(
                        urlTemplate:
                            'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                        userAgentPackageName: 'com.opassage.app',
                      ),
                      MarkerLayer(
                        markers: [
                          Marker(
                            point: point,
                            width: 42,
                            height: 42,
                            child: const Icon(
                              Icons.location_on,
                              color: Colors.red,
                              size: 40,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  Positioned.fill(
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: hasCoordinates
                            ? () => _openDirections(context, point)
                            : null,
                      ),
                    ),
                  ),
                  Positioned(
                    left: 12,
                    right: 12,
                    bottom: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 9,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.white.withValues(alpha: 0.94),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        hasCoordinates
                            ? "Touchez la carte pour ouvrir l'itinéraire"
                            : 'Position exacte indisponible',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _openDirections(BuildContext context, LatLng point) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => _InAppDirectionsPage(
          destination: point,
          title: room.establishmentName ?? room.name,
        ),
      ),
    );
  }
}

class _InAppDirectionsPage extends ConsumerStatefulWidget {
  final LatLng destination;
  final String title;

  const _InAppDirectionsPage({
    required this.destination,
    required this.title,
  });

  @override
  ConsumerState<_InAppDirectionsPage> createState() =>
      _InAppDirectionsPageState();
}

class _InAppDirectionsPageState extends ConsumerState<_InAppDirectionsPage> {
  LatLng? _currentPosition;
  List<LatLng> _routePoints = const [];
  double? _routeDistanceKm;
  double? _routeDurationMinutes;
  bool _isLoadingPosition = true;
  bool _isLoadingRoute = false;
  String? _positionError;
  String? _routeError;

  @override
  void initState() {
    super.initState();
    _loadCurrentPosition();
  }

  Future<void> _loadCurrentPosition() async {
    setState(() {
      _isLoadingPosition = true;
      _positionError = null;
      _routeError = null;
    });

    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        if (!mounted) return;
        setState(() {
          _positionError = 'Position actuelle indisponible';
          _isLoadingPosition = false;
        });
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );
      if (!mounted) return;
      final current = LatLng(position.latitude, position.longitude);
      setState(() {
        _currentPosition = current;
        _isLoadingPosition = false;
      });
      await _loadRoute(current);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _positionError = 'Impossible de recuperer votre position';
        _isLoadingPosition = false;
      });
    }
  }

  Future<void> _loadRoute(LatLng current) async {
    setState(() {
      _isLoadingRoute = true;
      _routeError = null;
      _routePoints = <LatLng>[current, widget.destination];
      _routeDistanceKm = null;
      _routeDurationMinutes = null;
    });

    final url = 'https://router.project-osrm.org/route/v1/driving/'
        '${current.longitude},${current.latitude};'
        '${widget.destination.longitude},${widget.destination.latitude}'
        '?overview=full&geometries=geojson&alternatives=false&steps=false';

    try {
      final response = await Dio().get<Map<String, dynamic>>(url);
      final routes = response.data?['routes'];
      if (routes is! List || routes.isEmpty) {
        throw const FormatException('No route');
      }

      final route = routes.first as Map<String, dynamic>;
      final geometry = route['geometry'];
      final coordinates =
          geometry is Map<String, dynamic> ? geometry['coordinates'] : null;
      if (coordinates is! List) {
        throw const FormatException('No coordinates');
      }

      final points = coordinates
          .whereType<List>()
          .where((coordinate) => coordinate.length >= 2)
          .map(
            (coordinate) => LatLng(
              (coordinate[1] as num).toDouble(),
              (coordinate[0] as num).toDouble(),
            ),
          )
          .toList(growable: false);

      if (!mounted) return;
      setState(() {
        _routePoints =
            points.isEmpty ? <LatLng>[current, widget.destination] : points;
        final rawDistance = (route['distance'] as num?)?.toDouble();
        final rawDuration = (route['duration'] as num?)?.toDouble();
        _routeDistanceKm = rawDistance == null ? null : rawDistance / 1000;
        _routeDurationMinutes = rawDuration == null ? null : rawDuration / 60;
        _isLoadingRoute = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _routeError =
            'Itineraire routier indisponible, orientation directe affichee.';
        _routePoints = <LatLng>[current, widget.destination];
        _isLoadingRoute = false;
      });
    }
  }

  Future<void> _openInGoogleMaps() async {
    final destination = widget.destination;
    final uri = Uri.parse(
      'https://www.google.com/maps/dir/?api=1&destination=${destination.latitude},${destination.longitude}&travelmode=driving',
    );
    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Impossible d'ouvrir Google Maps")),
      );
    }
  }

  double? get _directDistanceKm {
    final current = _currentPosition;
    if (current == null) return null;
    return const Distance().as(
      LengthUnit.Kilometer,
      current,
      widget.destination,
    );
  }

  LatLng get _initialCenter {
    final current = _currentPosition;
    if (current == null) return widget.destination;
    return LatLng(
      (current.latitude + widget.destination.latitude) / 2,
      (current.longitude + widget.destination.longitude) / 2,
    );
  }

  String _routeSummary() {
    if (_isLoadingPosition) return 'Recherche de votre position...';
    if (_isLoadingRoute) return 'Calcul du meilleur itineraire...';
    final distance = _routeDistanceKm ?? _directDistanceKm;
    if (distance != null) {
      final duration = _routeDurationMinutes;
      if (duration != null) {
        return 'Distance : ${distance.toStringAsFixed(1)} km - ${duration.round()} min environ';
      }
      return 'Distance approximative : ${distance.toStringAsFixed(1)} km';
    }
    return _positionError ?? 'Position actuelle indisponible';
  }

  @override
  Widget build(BuildContext context) {
    final isPremium = ref.watch(isOpasseurPremiumProvider);
    final current = _currentPosition;
    final routePoints = _routePoints.isNotEmpty
        ? _routePoints
        : current == null
            ? <LatLng>[]
            : <LatLng>[current, widget.destination];

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: isPremium ? AppColors.accent : AppColors.primary,
        foregroundColor: isPremium ? AppColors.primary : AppColors.white,
        title: const Text('Itineraire'),
      ),
      body: Stack(
        children: [
          FlutterMap(
            options: MapOptions(
              initialCenter: _initialCenter,
              initialZoom: current == null ? 15 : 13,
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.opassage.app',
              ),
              if (routePoints.isNotEmpty)
                PolylineLayer(
                  polylines: [
                    Polyline(
                      points: routePoints,
                      color: AppColors.primary,
                      strokeWidth: 5,
                    ),
                  ],
                ),
              MarkerLayer(
                markers: [
                  if (current != null)
                    Marker(
                      point: current,
                      width: 44,
                      height: 44,
                      child: Container(
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.16),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.my_location,
                          color: AppColors.primary,
                          size: 30,
                        ),
                      ),
                    ),
                  Marker(
                    point: widget.destination,
                    width: 48,
                    height: 48,
                    child: const Icon(
                      Icons.location_on,
                      color: Colors.red,
                      size: 44,
                    ),
                  ),
                ],
              ),
            ],
          ),
          Positioned(
            left: 16,
            right: 16,
            bottom: 20 + MediaQuery.of(context).padding.bottom,
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(14),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x26000000),
                    blurRadius: 18,
                    offset: Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.title,
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _routeSummary(),
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (_routeError != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      _routeError!,
                      style: TextStyle(
                        color: Colors.red.shade700,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _openInGoogleMaps,
                      icon: const Icon(Icons.navigation_outlined),
                      label: const Text('Ouvrir dans Google Maps'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: AppColors.accent,
                      ),
                    ),
                  ),
                  if (!_isLoadingPosition && current == null) ...[
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: _loadCurrentPosition,
                        icon: const Icon(Icons.my_location),
                        label: const Text('Autoriser ma position'),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PricingSection extends StatelessWidget {
  final List<RoomPricing> pricings;

  const _PricingSection({required this.pricings});

  @override
  Widget build(BuildContext context) {
    return _SectionCard(
      margin: const EdgeInsets.fromLTRB(18, 14, 18, 0),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _SectionTitle('Tarification'),
          const SizedBox(height: 12),
          Table(
            columnWidths: const {
              0: FlexColumnWidth(1.4),
              1: FlexColumnWidth(1),
              2: FlexColumnWidth(1),
            },
            children: [
              const TableRow(
                children: [
                  SizedBox(),
                  Padding(
                    padding: EdgeInsets.fromLTRB(8, 8, 4, 10),
                    child: Text(
                      'Tarifs en\nsemaine',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.fromLTRB(8, 8, 4, 10),
                    child: Text(
                      'Tarifs en\nweekend',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ],
              ),
              ...pricings.map(
                (p) => TableRow(
                  decoration: BoxDecoration(
                    border: Border(
                      top: BorderSide(
                        color: AppColors.primary.withValues(alpha: 0.14),
                        width: 0.7,
                      ),
                    ),
                  ),
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(0, 11, 8, 11),
                      child: Text(
                        '${p.durationLabel}\nAnnulation: ${p.cancellationLabel}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textPrimary,
                          height: 1.25,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(8, 11, 4, 11),
                      child: Text(
                        p.weekdayLabel,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.primary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(8, 11, 4, 11),
                      child: Text(
                        p.weekendLabel,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.primary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry margin;
  final EdgeInsetsGeometry padding;

  const _SectionCard({
    required this.child,
    required this.margin,
    this.padding = const EdgeInsets.all(16),
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: margin,
      child: Container(
        width: double.infinity,
        padding: padding,
        decoration: BoxDecoration(
          color: const Color(0xFFF1F1F1),
          borderRadius: BorderRadius.circular(8),
        ),
        child: child,
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;

  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        color: AppColors.primary,
        fontSize: 19,
        fontWeight: FontWeight.w900,
      ),
    );
  }
}

class _ReserveButton extends StatelessWidget {
  final VoidCallback onTap;

  const _ReserveButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(
        20,
        12,
        20,
        12 + MediaQuery.of(context).padding.bottom,
      ),
      decoration: BoxDecoration(
        color: AppColors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SizedBox(
        width: double.infinity,
        child: ElevatedButton(
          onPressed: onTap,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: AppColors.accent,
            padding: const EdgeInsets.symmetric(vertical: 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(30),
            ),
            elevation: 0,
          ),
          child: const Text(
            'Commander',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
      ),
    );
  }
}

class _LoadingView extends StatelessWidget {
  const _LoadingView();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: AppColors.white,
      body: Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      ),
    );
  }
}

class _ErrorView extends ConsumerWidget {
  final VoidCallback onRetry;
  final String fallbackRoute;
  final bool hostView;

  const _ErrorView({
    required this.onRetry,
    required this.fallbackRoute,
    required this.hostView,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isPremium = !hostView && ref.watch(isOpasseurPremiumProvider);
    return Scaffold(
      backgroundColor: AppColors.white,
      appBar: AppBar(
        backgroundColor: isPremium ? AppColors.accent : AppColors.primary,
        leading: BackButton(
          color: isPremium ? AppColors.primary : AppColors.white,
          onPressed: () => context.goBack(fallbackRoute),
        ),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline,
                  color: AppColors.primary, size: 48),
              const SizedBox(height: 16),
              const Text(
                'Impossible de charger la chambre.',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: onRetry,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: AppColors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
                child: const Text('Réessayer'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
