import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:opassage/core/router/app_router.dart';
import 'package:opassage/core/theme/app_theme.dart';
import 'package:opassage/features/favorites/presentation/providers/favorite_providers.dart';
import 'package:opassage/features/room/domain/models/room_detail.dart';
import 'package:opassage/features/room/presentation/providers/room_detail_provider.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

class RoomDetailPage extends ConsumerStatefulWidget {
  final String roomId;

  const RoomDetailPage({super.key, required this.roomId});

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
    final isFavorite = _favoriteOverride ??
        ref.watch(isFavoriteProvider(widget.roomId)).value ??
        false;

    return Scaffold(
      backgroundColor: AppColors.white,
      body: asyncRoom.when(
        loading: () => const _LoadingView(),
        error: (e, _) => _ErrorView(
          onRetry: () => ref.refresh(roomDetailProvider(widget.roomId)),
        ),
        data: (room) => _RoomContent(
          room: room,
          currentPhoto: _currentPhoto,
          pageController: _pageController,
          isFavorite: isFavorite,
          onToggleFavorite: () => _toggleFavorite(isFavorite),
          onPhotoChanged: (i) => setState(() => _currentPhoto = i),
          onReserve: () => context.push(AppRoutes.booking, extra: room),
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

  const _RoomContent({
    required this.room,
    required this.currentPhoto,
    required this.pageController,
    required this.isFavorite,
    required this.onToggleFavorite,
    required this.onPhotoChanged,
    required this.onReserve,
  });

  @override
  Widget build(BuildContext context) {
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
              ),
            ),
            SliverToBoxAdapter(child: _InfoSection(room: room)),
            if (room.features.isNotEmpty)
              SliverToBoxAdapter(child: _FeatureChips(features: room.features)),
            SliverToBoxAdapter(child: _PolicySection(room: room)),
            SliverToBoxAdapter(child: _DescriptionSection(room: room)),
            SliverToBoxAdapter(child: _LocationSection(room: room)),
            if (room.pricings.isNotEmpty)
              SliverToBoxAdapter(
                child: _PricingSection(pricings: room.sortedPricings),
              ),
            const SliverToBoxAdapter(child: SizedBox(height: 104)),
          ],
        ),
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

class _PhotoCarousel extends StatelessWidget {
  final RoomDetail room;
  final int currentPhoto;
  final PageController pageController;
  final bool isFavorite;
  final VoidCallback onToggleFavorite;
  final ValueChanged<int> onPhotoChanged;

  const _PhotoCarousel({
    required this.room,
    required this.currentPhoto,
    required this.pageController,
    required this.isFavorite,
    required this.onToggleFavorite,
    required this.onPhotoChanged,
  });

  @override
  Widget build(BuildContext context) {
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
            onTap: () => context.goBack(AppRoutes.home),
          ),
        ),
        Positioned(
          top: topPadding + 10,
          left: 70,
          right: 70,
          child: const Center(
            child: Text(
              'Résultat de recherche',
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
          child: Icon(icon, color: color, size: 22),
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
    'chambre': Icons.bed_outlined,
    'salon': Icons.weekend_outlined,
    'salle de bain': Icons.bathtub_outlined,
    'piscine': Icons.pool,
    'ascenseur': Icons.elevator_outlined,
    'cuisine': Icons.kitchen_outlined,
    'baignoire': Icons.bathtub_outlined,
    'jacuzzi': Icons.hot_tub_outlined,
    'wifi': Icons.wifi,
    'parking': Icons.local_parking,
    'clim': Icons.ac_unit,
    'tv': Icons.tv,
  };

  IconData _iconFor(String name) {
    final lower = name.toLowerCase();
    for (final entry in _chipIcons.entries) {
      if (lower.contains(entry.key)) return entry.value;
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
              subtitle:
                  'Accès: ${room.accessLabel}\nAnnulation: ${room.cancellationLabel}',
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

class _DescriptionSection extends StatelessWidget {
  final RoomDetail room;

  const _DescriptionSection({required this.room});

  @override
  Widget build(BuildContext context) {
    final grouped = room.featuresByCategory;

    return _SectionCard(
      margin: const EdgeInsets.fromLTRB(18, 14, 18, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _SectionTitle('Détails et description établissement'),
          if (room.description != null && room.description!.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              room.description!,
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
            const _SectionTitle('Catégorie et tous les équipements'),
            const SizedBox(height: 10),
            ...grouped.entries.map(
              (entry) => _FeatureCategory(
                category: entry.key,
                features: entry.value,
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
          _TwoColumnList(features: features),
        ],
      ),
    );
  }
}

class _TwoColumnList extends StatelessWidget {
  final List<RoomFeature> features;

  const _TwoColumnList({required this.features});

  @override
  Widget build(BuildContext context) {
    final rows = (features.length / 2).ceil();
    return Column(
      children: List.generate(rows, (row) {
        final left = features[row * 2];
        final right =
            row * 2 + 1 < features.length ? features[row * 2 + 1] : null;
        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(
            children: [
              Expanded(child: _FeatureText(feature: left)),
              const SizedBox(width: 12),
              Expanded(
                child: right == null
                    ? const SizedBox.shrink()
                    : _FeatureText(feature: right),
              ),
            ],
          ),
        );
      }),
    );
  }
}

class _FeatureText extends StatelessWidget {
  final RoomFeature feature;

  const _FeatureText({required this.feature});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.check_box, size: 17, color: AppColors.primary),
        const SizedBox(width: 7),
        Expanded(
          child: Text(
            feature.detailLabel,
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
                            ? "Touchez la carte pour lancer l'itinéraire"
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

  Future<void> _openDirections(BuildContext context, LatLng point) async {
    final uri = Uri.parse(
      'https://www.google.com/maps/dir/?api=1&destination=${point.latitude},${point.longitude}&travelmode=driving',
    );
    var launched = await launchUrl(uri, mode: LaunchMode.inAppBrowserView);
    if (!launched) {
      launched = await launchUrl(uri, mode: LaunchMode.platformDefault);
    }
    if (!launched) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Impossible d'ouvrir l'itinéraire")),
      );
    }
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
                        p.durationLabel,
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
            'Réserver',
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

class _ErrorView extends StatelessWidget {
  final VoidCallback onRetry;

  const _ErrorView({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        leading: BackButton(
          color: AppColors.white,
          onPressed: () => context.goBack(AppRoutes.home),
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
