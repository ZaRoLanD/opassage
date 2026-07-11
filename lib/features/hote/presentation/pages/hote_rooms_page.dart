import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:opassage/core/router/app_router.dart';
import 'package:opassage/core/theme/app_theme.dart';
import 'package:opassage/core/utils/image_url.dart';
import 'package:opassage/core/utils/toast_service.dart';
import 'package:opassage/features/hote/domain/models/host_models.dart';
import 'package:opassage/features/hote/presentation/providers/hote_providers.dart';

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

  @override
  Widget build(BuildContext context) {
    final rooms = ref.watch(hoteRoomsProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header violet
          Container(
            padding: const EdgeInsets.fromLTRB(8, 8, 16, 22),
            decoration: const BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.only(
                bottomLeft: Radius.circular(28),
                bottomRight: Radius.circular(28),
              ),
            ),
            child: SafeArea(
              bottom: false,
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => context.goBack(AppRoutes.hoteHome),
                    icon: const Icon(Icons.arrow_back_ios_new,
                        color: AppColors.accent, size: 20),
                  ),
                  const Expanded(
                    child: Text(
                      'Liste des espaces',
                      style: TextStyle(
                        color: AppColors.accent,
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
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
                    onSelected: (v) => setState(
                        () => _typeFilter = v == 'ALL' ? null : v),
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
              loading: () => const Center(
                  child:
                      CircularProgressIndicator(color: AppColors.primary)),
              error: (e, _) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        e.toString().replaceFirst('Exception: ', ''),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            color: AppColors.textSecondary),
                      ),
                      const SizedBox(height: 12),
                      FilledButton(
                        style: FilledButton.styleFrom(
                            backgroundColor: AppColors.primary),
                        onPressed: () =>
                            ref.invalidate(hoteRoomsProvider),
                        child: const Text('Réessayer'),
                      ),
                    ],
                  ),
                ),
              ),
              data: (all) {
                final q = _search.trim().toLowerCase();
                var items = _typeFilter == null
                    ? all
                    : all
                        .where((r) => r.establishmentType == _typeFilter)
                        .toList();
                if (q.isNotEmpty) {
                  items = items
                      .where((r) =>
                          r.name.toLowerCase().contains(q) ||
                          r.establishmentName
                              .toLowerCase()
                              .contains(q) ||
                          (r.city ?? '').toLowerCase().contains(q) ||
                          (r.neighborhood ?? '')
                              .toLowerCase()
                              .contains(q))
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
                          style: const TextStyle(
                              color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                  );
                }
                return RefreshIndicator(
                  color: AppColors.primary,
                  onRefresh: () async =>
                      ref.invalidate(hoteRoomsProvider),
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
                    itemCount: items.length,
                    separatorBuilder: (_, __) =>
                        const SizedBox(height: 12),
                    itemBuilder: (context, i) => _RoomCard(items[i]),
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

class _RoomCard extends ConsumerWidget {
  final HostRoom room;

  const _RoomCard(this.room);

  void _showDetails(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              room.name,
              style: const TextStyle(
                color: AppColors.primary,
                fontWeight: FontWeight.w800,
                fontSize: 18,
              ),
            ),
            Text(
              room.establishmentName,
              style: const TextStyle(
                  fontSize: 13, color: AppColors.textSecondary),
            ),
            if (room.description?.isNotEmpty == true) ...[
              const SizedBox(height: 10),
              Text(room.description!,
                  style: const TextStyle(fontSize: 13.5)),
            ],
            const SizedBox(height: 12),
            ...room.pricings.map(
              (p) => Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        switch (p.pricingType) {
                          'REPOS' => 'Repos / Dayuse',
                          'HALF_DAY' => 'Demi-journée',
                          'SHORT_STAY' => 'Court séjour',
                          'LONG_STAY' => 'Long séjour',
                          _ => p.pricingType,
                        },
                        style: const TextStyle(fontSize: 13.5),
                      ),
                    ),
                    Text(
                      '${_fcfa.format(p.weekdayPrice)} FCFA',
                      style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final photo = ImageUrl.resolve(room.coverPhotoUrl);
    final pricing = room.mainPricing;
    final location = [room.neighborhood, room.city]
        .whereType<String>()
        .join(', ');

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox(
                  width: 130,
                  height: 104,
                  child: photo != null
                      ? Image.network(photo, fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) =>
                              const _PhotoFallback())
                      : const _PhotoFallback(),
                ),
              ),
              const SizedBox(height: 6),
              SizedBox(
                width: 130,
                child: Text(
                  room.establishmentName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  room.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w800,
                    fontSize: 17,
                  ),
                ),
                if (location.isNotEmpty)
                  Row(
                    children: [
                      const Icon(Icons.location_on,
                          size: 14, color: AppColors.primary),
                      const SizedBox(width: 2),
                      Expanded(
                        child: Text(
                          location,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 12.5,
                              color: AppColors.textSecondary),
                        ),
                      ),
                    ],
                  ),
                const SizedBox(height: 4),
                if (pricing != null)
                  Text.rich(
                    TextSpan(
                      text:
                          '${_fcfa.format(pricing.weekdayPrice)} FCFA ',
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w900,
                        fontSize: 17,
                      ),
                      children: [
                        TextSpan(
                          text: pricing.unitLabel,
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 8),
                if (room.features.isNotEmpty)
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: room.features
                        .take(5)
                        .map(
                          (f) => Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: AppColors.primary,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              f,
                              style: const TextStyle(
                                color: AppColors.accent,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        )
                        .toList(),
                  ),
                const SizedBox(height: 8),
                Text(
                  '${room.capacity} adulte${room.capacity > 1 ? 's' : ''}',
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton.icon(
                      onPressed: () => _showDetails(context),
                      icon: const Icon(Icons.help_outline, size: 16),
                      label: const Text('Détails'),
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.textPrimary,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () => ToastService.info(context,
                          'Modification des espaces — bientôt disponible'),
                      icon: const Icon(Icons.edit_note, size: 18),
                      label: const Text('Modifier'),
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.textPrimary,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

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
