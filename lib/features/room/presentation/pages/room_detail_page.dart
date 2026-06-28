import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:opassage/core/router/app_router.dart';
import 'package:opassage/core/theme/app_theme.dart';
import 'package:opassage/features/room/domain/models/room_detail.dart';
import 'package:opassage/features/room/presentation/providers/room_detail_provider.dart';

class RoomDetailPage extends ConsumerStatefulWidget {
  final String roomId;

  const RoomDetailPage({super.key, required this.roomId});

  @override
  ConsumerState<RoomDetailPage> createState() => _RoomDetailPageState();
}

class _RoomDetailPageState extends ConsumerState<RoomDetailPage> {
  int _currentPhoto = 0;
  final _pageController = PageController();

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final asyncRoom = ref.watch(roomDetailProvider(widget.roomId));

    return Scaffold(
      backgroundColor: AppColors.background,
      body: asyncRoom.when(
        loading: () => const _LoadingView(),
        error: (e, _) => _ErrorView(
          message: e.toString(),
          onRetry: () => ref.refresh(roomDetailProvider(widget.roomId)),
        ),
        data: (room) => _RoomContent(
          room: room,
          currentPhoto: _currentPhoto,
          pageController: _pageController,
          onPhotoChanged: (i) => setState(() => _currentPhoto = i),
          onReserve: () => context.push(
            AppRoutes.booking,
            extra: room,
          ),
        ),
      ),
    );
  }
}

// ── Content principal ─────────────────────────────

class _RoomContent extends StatelessWidget {
  final RoomDetail room;
  final int currentPhoto;
  final PageController pageController;
  final ValueChanged<int> onPhotoChanged;
  final VoidCallback onReserve;

  const _RoomContent({
    required this.room,
    required this.currentPhoto,
    required this.pageController,
    required this.onPhotoChanged,
    required this.onReserve,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        CustomScrollView(
          slivers: [
            // ── Photo carousel ─────────────────────
            SliverToBoxAdapter(
              child: _PhotoCarousel(
                room: room,
                currentPhoto: currentPhoto,
                pageController: pageController,
                onPhotoChanged: onPhotoChanged,
              ),
            ),

            // ── Infos principales ──────────────────
            SliverToBoxAdapter(
              child: _InfoSection(room: room),
            ),

            // ── Feature chips ─────────────────────
            if (room.features.isNotEmpty)
              SliverToBoxAdapter(
                child: _FeatureChips(features: room.features),
              ),

            // ── Politique ─────────────────────────
            SliverToBoxAdapter(
              child: _PolicySection(room: room),
            ),

            // ── Description + features groupées ───
            SliverToBoxAdapter(
              child: _DescriptionSection(room: room),
            ),

            // ── Emplacement (static) ───────────────
            const SliverToBoxAdapter(
              child: _LocationSection(),
            ),

            // ── Tarification ──────────────────────
            if (room.pricings.isNotEmpty)
              SliverToBoxAdapter(
                child: _PricingSection(pricings: room.sortedPricings),
              ),

            // Espace pour le bouton bas
            const SliverToBoxAdapter(child: SizedBox(height: 100)),
          ],
        ),

        // ── Bouton Réserver (persistant) ───────────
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

// ── Photo carousel ────────────────────────────────

class _PhotoCarousel extends StatelessWidget {
  final RoomDetail room;
  final int currentPhoto;
  final PageController pageController;
  final ValueChanged<int> onPhotoChanged;

  const _PhotoCarousel({
    required this.room,
    required this.currentPhoto,
    required this.pageController,
    required this.onPhotoChanged,
  });

  @override
  Widget build(BuildContext context) {
    final photos = room.sortedPhotos;

    return Stack(
      children: [
        SizedBox(
          height: 280,
          child: photos.isEmpty
              ? _PhotoPlaceholder(type: '')
              : PageView.builder(
                  controller: pageController,
                  onPageChanged: onPhotoChanged,
                  itemCount: photos.length,
                  itemBuilder: (_, i) => Image.network(
                    photos[i].photoUrl,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) =>
                        const _PhotoPlaceholder(type: ''),
                  ),
                ),
        ),

        // Retour
        Positioned(
          top: MediaQuery.of(context).padding.top + 8,
          left: 16,
          child: GestureDetector(
            onTap: () => Navigator.of(context).pop(),
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.35),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.arrow_back,
                  color: Colors.white, size: 20),
            ),
          ),
        ),

        // Titre
        Positioned(
          top: MediaQuery.of(context).padding.top + 10,
          left: 0,
          right: 0,
          child: const Center(
            child: Text(
              'Résultat de la recherche',
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w700,
                shadows: [Shadow(color: Colors.black45, blurRadius: 6)],
              ),
            ),
          ),
        ),

        // Favoris
        Positioned(
          top: MediaQuery.of(context).padding.top + 8,
          right: 16,
          child: Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.35),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.favorite_border,
                color: Colors.white, size: 20),
          ),
        ),

        // Express badge
        if (room.isExpress)
          Positioned(
            top: MediaQuery.of(context).padding.top + 48,
            left: 16,
            child: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.accent,
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Text(
                'Express',
                style: TextStyle(
                  color: AppColors.primary,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),

        // Indicateurs de page
        if (photos.length > 1)
          Positioned(
            bottom: 12,
            left: 0,
            right: 0,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(photos.length, (i) {
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  width: i == currentPhoto ? 16 : 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: i == currentPhoto
                        ? AppColors.accent
                        : Colors.white.withOpacity(0.5),
                    borderRadius: BorderRadius.circular(3),
                  ),
                );
              }),
            ),
          ),
      ],
    );
  }
}

class _PhotoPlaceholder extends StatelessWidget {
  final String type;
  const _PhotoPlaceholder({required this.type});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.primary.withOpacity(0.1),
      child: Center(
        child: Icon(
          type == 'HOTEL' ? Icons.hotel : Icons.home_work_outlined,
          size: 60,
          color: AppColors.primary.withOpacity(0.3),
        ),
      ),
    );
  }
}

// ── Infos principales ─────────────────────────────

class _InfoSection extends StatelessWidget {
  final RoomDetail room;
  const _InfoSection({required this.room});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              room.establishmentName ?? room.name,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          const SizedBox(width: 8),
          // Location badge
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.08),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              room.name,
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Feature chips ─────────────────────────────────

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
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: SizedBox(
        height: 36,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          itemCount: features.length,
          separatorBuilder: (_, __) => const SizedBox(width: 8),
          itemBuilder: (_, i) {
            final f = features[i];
            return Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(_iconFor(f.featureName),
                      size: 13, color: AppColors.accent),
                  const SizedBox(width: 5),
                  Text(
                    f.chipLabel,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

// ── Section Politique ─────────────────────────────

class _PolicySection extends StatelessWidget {
  final RoomDetail room;
  const _PolicySection({required this.room});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Table(
          columnWidths: const {
            0: FlexColumnWidth(1.2),
            1: FlexColumnWidth(1.2),
            2: FlexColumnWidth(1),
          },
          children: [
            // Headers
            TableRow(
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(16),
                  topRight: Radius.circular(16),
                ),
              ),
              children: const [
                _TableHeader('Politique'),
                _TableHeader('Service'),
                _TableHeader('Note'),
              ],
            ),
            // Row 1
            TableRow(
              children: [
                _TableCell(
                    label: 'Arrivée',
                    value: room.accessBeforeMinutes > 0
                        ? room.accessLabel
                        : 'Flexible'),
                const _TableCell(label: 'Disponible', value: '24H/24'),
                const _TableCell(label: '', value: '—'),
              ],
            ),
            // Row 2
            TableRow(
              children: [
                _TableCell(
                    label: 'Annulation',
                    value: room.cancellationLabel),
                const _TableCell(label: '', value: '7j/7'),
                const _TableCell(label: '', value: '—'),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _TableHeader extends StatelessWidget {
  final String text;
  const _TableHeader(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: AppColors.textPrimary,
        ),
      ),
    );
  }
}

class _TableCell extends StatelessWidget {
  final String label;
  final String value;
  const _TableCell({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (label.isNotEmpty)
            Text(
              label,
              style: const TextStyle(
                fontSize: 10,
                color: AppColors.textSecondary,
              ),
            ),
          Text(
            value,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Description + features ────────────────────────

class _DescriptionSection extends StatelessWidget {
  final RoomDetail room;
  const _DescriptionSection({required this.room});

  @override
  Widget build(BuildContext context) {
    final grouped = room.featuresByCategory;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Détails et description',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            if (room.description != null && room.description!.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                room.description!,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                  height: 1.5,
                ),
              ),
            ],
            if (grouped.isNotEmpty) ...[
              const SizedBox(height: 12),
              ...grouped.entries.map((entry) => _FeatureCategory(
                    category: entry.key,
                    features: entry.value,
                  )),
            ],
          ],
        ),
      ),
    );
  }
}

class _FeatureCategory extends StatelessWidget {
  final String category;
  final List<RoomFeature> features;
  const _FeatureCategory(
      {required this.category, required this.features});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 6, top: 4),
          child: Text(
            category,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppColors.primary,
            ),
          ),
        ),
        // 2 colonnes
        _TwoColumnList(features: features),
        const SizedBox(height: 8),
      ],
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
            (row * 2 + 1 < features.length) ? features[row * 2 + 1] : null;
        return Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Row(
            children: [
              Expanded(child: _CheckItem(feature: left)),
              if (right != null)
                Expanded(child: _CheckItem(feature: right))
              else
                const Expanded(child: SizedBox()),
            ],
          ),
        );
      }),
    );
  }
}

class _CheckItem extends StatelessWidget {
  final RoomFeature feature;
  const _CheckItem({required this.feature});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.check_box_outlined,
            size: 14, color: AppColors.primary),
        const SizedBox(width: 4),
        Expanded(
          child: Text(
            feature.detailLabel,
            style: const TextStyle(
              fontSize: 11,
              color: AppColors.textPrimary,
              height: 1.3,
            ),
          ),
        ),
      ],
    );
  }
}

// ── Emplacement ───────────────────────────────────

class _LocationSection extends StatelessWidget {
  const _LocationSection();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Emplacement',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Container(
              height: 160,
              color: const Color(0xFFE8E8E8),
              child: Stack(
                children: [
                  // Grille imitant une carte
                  CustomPaint(
                    size: Size(MediaQuery.of(context).size.width - 32, 160),
                    painter: _MapGridPainter(),
                  ),
                  // Marqueur central
                  Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: const BoxDecoration(
                            color: AppColors.primary,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.restaurant,
                              color: AppColors.white, size: 16),
                        ),
                        const SizedBox(height: 40),
                      ],
                    ),
                  ),
                  const Center(
                    child: Icon(Icons.location_on,
                        color: Colors.red, size: 36),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MapGridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.grey.withOpacity(0.25)
      ..strokeWidth = 1;

    // Lignes horizontales
    for (double y = 0; y < size.height; y += 30) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
    // Lignes verticales
    for (double x = 0; x < size.width; x += 40) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }

    // Rues principales (plus épaisses)
    final road = Paint()
      ..color = Colors.white.withOpacity(0.8)
      ..strokeWidth = 6;
    canvas.drawLine(
        Offset(size.width * 0.3, 0), Offset(size.width * 0.45, size.height), road);
    canvas.drawLine(
        Offset(0, size.height * 0.55), Offset(size.width, size.height * 0.45), road);
  }

  @override
  bool shouldRepaint(_) => false;
}

// ── Tarification ──────────────────────────────────

class _PricingSection extends StatelessWidget {
  final List<RoomPricing> pricings;
  const _PricingSection({required this.pricings});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Tarification',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          Container(
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.04),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Table(
              columnWidths: const {
                0: FlexColumnWidth(1.4),
                1: FlexColumnWidth(1),
                2: FlexColumnWidth(1),
              },
              children: [
                // Header
                TableRow(
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(16),
                      topRight: Radius.circular(16),
                    ),
                  ),
                  children: const [
                    SizedBox(),
                    Padding(
                      padding: EdgeInsets.all(12),
                      child: Text(
                        'Tarifs en\nsemaine',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    Padding(
                      padding: EdgeInsets.all(12),
                      child: Text(
                        'Tarifs en\nweekend',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
                // Rows
                ...pricings.map(
                  (p) => TableRow(
                    decoration: const BoxDecoration(
                      border: Border(
                        top: BorderSide(
                            color: AppColors.greyLight, width: 0.5),
                      ),
                    ),
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
                        child: Text(
                          p.durationLabel,
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.textSecondary,
                            height: 1.3,
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
                        child: Text(
                          p.weekdayLabel,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
                        child: Text(
                          p.weekendLabel,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Bouton Réserver ───────────────────────────────

class _ReserveButton extends StatelessWidget {
  final VoidCallback onTap;
  const _ReserveButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(
          20, 12, 20, 12 + MediaQuery.of(context).padding.bottom),
      decoration: BoxDecoration(
        color: AppColors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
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
              fontWeight: FontWeight.w700,
              letterSpacing: 0.5,
            ),
          ),
        ),
      ),
    );
  }
}

// ── États chargement / erreur ─────────────────────

class _LoadingView extends StatelessWidget {
  const _LoadingView();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: AppColors.background,
      body: Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _ErrorView({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        leading: BackButton(color: AppColors.white, onPressed: () => Navigator.of(context).pop()),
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
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: onRetry,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: AppColors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20)),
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
