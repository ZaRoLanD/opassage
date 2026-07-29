import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:opassage/core/router/app_router.dart';
import 'package:opassage/core/theme/app_theme.dart';
import 'package:opassage/features/search/domain/models/location.dart';
import 'package:opassage/features/search/domain/models/pricing_filter.dart';
import 'package:opassage/features/search/presentation/providers/search_notifier.dart';

enum _SearchMode { destination, nearby }

class SearchPage extends ConsumerStatefulWidget {
  const SearchPage({super.key});

  @override
  ConsumerState<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends ConsumerState<SearchPage> {
  static const _radiusOptions = [2.0, 5.0, 10.0, 15.0, 20.0];
  static const _budgetOptions = <double?>[
    5000,
    10000,
    15000,
    25000,
    50000,
    null,
  ];

  final _destinationController = TextEditingController();
  Timer? _searchDebounce;

  late _SearchMode _mode;
  Location? _location;
  String? _type;
  PricingFilter? _pricing;
  double? _maxBudget;
  double _radiusKm = 5;
  bool _isSubmitting = false;
  bool _destinationSearchRequested = false;

  @override
  void initState() {
    super.initState();
    final current = ref.read(searchNotifierProvider);
    _mode =
        current.hasRadiusFilter ? _SearchMode.nearby : _SearchMode.destination;
    _location = current.selectedLocation;
    _type = current.selectedType;
    _pricing = current.pricingFilter;
    _maxBudget = current.maxBudget;
    _radiusKm = current.radiusKm ?? 5;
    _destinationController.text = current.selectedLocation?.displayName ?? '';
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _destinationController.dispose();
    super.dispose();
  }

  void _onDestinationChanged(String value) {
    if (_location?.displayName != value) {
      setState(() {
        _location = null;
        _destinationSearchRequested = false;
      });
    }
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 350), () {
      if (value.trim().length >= 2 && mounted) {
        setState(() => _destinationSearchRequested = true);
      }
      ref.read(searchNotifierProvider.notifier).searchLocations(value);
    });
  }

  void _selectLocation(Location location) {
    setState(() {
      _location = location;
      _destinationController.text = location.displayName;
      _destinationSearchRequested = false;
    });
    ref.read(searchNotifierProvider.notifier).clearSuggestions();
    FocusScope.of(context).unfocus();
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;

    if (_mode == _SearchMode.destination && _location == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Choisissez une ville ou une commune dans la liste.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);
    final notifier = ref.read(searchNotifierProvider.notifier);

    if (_mode == _SearchMode.nearby) {
      final position =
          await ref.read(locationServiceProvider).getCurrentPosition();
      if (position == null) {
        if (!mounted) return;
        setState(() => _isSubmitting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Activez la localisation et autorisez O’Passage à y accéder.',
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      }
      await notifier.searchWithCriteria(
        nearMePosition: position,
        type: _type,
        pricingFilter: _pricing,
        maxBudget: _maxBudget,
        radiusKm: _radiusKm,
      );
    } else {
      await notifier.searchWithCriteria(
        location: _location,
        type: _type,
        pricingFilter: _pricing,
        maxBudget: _maxBudget,
      );
    }

    if (!mounted) return;
    setState(() => _isSubmitting = false);
    final error = ref.read(searchNotifierProvider).error;
    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error), behavior: SnackBarBehavior.floating),
      );
      return;
    }
    context.push(AppRoutes.searchMap);
  }

  @override
  Widget build(BuildContext context) {
    final searchState = ref.watch(searchNotifierProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF8F7FB),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF8F7FB),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          onPressed: () => context.goBack(AppRoutes.home),
          icon: const Icon(Icons.arrow_back, color: AppColors.primary),
          tooltip: 'Retour',
        ),
        title: const Text(
          'Trouver un séjour',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 21,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      body: ListView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          _ModeSelector(
            mode: _mode,
            onChanged: (mode) {
              setState(() => _mode = mode);
              FocusScope.of(context).unfocus();
            },
          ),
          const SizedBox(height: 24),
          if (_mode == _SearchMode.destination) ...[
            const _SectionTitle(
              title: 'Où allez-vous ?',
              subtitle: 'Recherchez une ville ou une commune',
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _destinationController,
              onChanged: _onDestinationChanged,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Ex. Cocody, Marcory, Grand-Bassam',
                prefixIcon: const Icon(Icons.search, color: AppColors.primary),
                suffixIcon: searchState.isLoadingSuggestions
                    ? const Padding(
                        padding: EdgeInsets.all(14),
                        child: SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.primary,
                          ),
                        ),
                      )
                    : _destinationController.text.isEmpty
                        ? null
                        : IconButton(
                            onPressed: () {
                              _destinationController.clear();
                              setState(() {
                                _location = null;
                                _destinationSearchRequested = false;
                              });
                              ref
                                  .read(searchNotifierProvider.notifier)
                                  .clearSuggestions();
                            },
                            icon: const Icon(Icons.close),
                            tooltip: 'Effacer',
                          ),
                filled: true,
                fillColor: AppColors.white,
                border: _fieldBorder(AppColors.greyLight),
                enabledBorder: _fieldBorder(AppColors.greyLight),
                focusedBorder: _fieldBorder(AppColors.primary, width: 1.5),
              ),
            ),
            if (searchState.suggestions.isNotEmpty) ...[
              const SizedBox(height: 8),
              Container(
                constraints: const BoxConstraints(maxHeight: 220),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  border: Border.all(color: AppColors.greyLight),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: ListView.separated(
                  shrinkWrap: true,
                  padding: EdgeInsets.zero,
                  itemCount: searchState.suggestions.length,
                  separatorBuilder: (_, __) =>
                      const Divider(height: 1, color: AppColors.greyLight),
                  itemBuilder: (_, index) {
                    final suggestion = searchState.suggestions[index];
                    return ListTile(
                      dense: true,
                      leading: const Icon(
                        Icons.location_on_outlined,
                        color: AppColors.primary,
                      ),
                      title: Text(
                        suggestion.displayName,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      onTap: () => _selectLocation(suggestion),
                    );
                  },
                ),
              ),
            ] else if (_destinationSearchRequested &&
                !searchState.isLoadingSuggestions &&
                _location == null) ...[
              const SizedBox(height: 10),
              const _EmptyDestinationMessage(),
            ],
          ] else ...[
            const _SectionTitle(
              title: 'Rayon de recherche',
              subtitle: 'Autour de votre position actuelle',
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _radiusOptions
                  .map(
                    (radius) => _SelectionChip(
                      label: '${radius.round()} km',
                      selected: _radiusKm == radius,
                      onTap: () => setState(() => _radiusKm = radius),
                    ),
                  )
                  .toList(),
            ),
          ],
          const SizedBox(height: 28),
          const _SectionTitle(
            title: 'Que recherchez-vous ?',
            subtitle: 'Vous pouvez aussi afficher les deux',
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _ChoiceTile(
                  label: 'Hôtel',
                  icon: Icons.apartment_outlined,
                  selected: _type == 'HOTEL',
                  onTap: () =>
                      setState(() => _type = _type == 'HOTEL' ? null : 'HOTEL'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _ChoiceTile(
                  label: 'Résidence',
                  icon: Icons.home_work_outlined,
                  selected: _type == 'RESIDENCE_MEUBLEE',
                  onTap: () => setState(
                    () => _type = _type == 'RESIDENCE_MEUBLEE'
                        ? null
                        : 'RESIDENCE_MEUBLEE',
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 28),
          const _SectionTitle(
            title: 'Quel type de séjour ?',
            subtitle: 'Choisissez la formule qui vous convient',
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: PricingFilter.values
                .map(
                  (pricing) => _StayChoice(
                    label: _pricingLabel(pricing),
                    icon: pricing.icon,
                    selected: _pricing == pricing,
                    onTap: () => setState(
                      () => _pricing = _pricing == pricing ? null : pricing,
                    ),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 28),
          const _SectionTitle(
            title: 'Votre budget maximum',
            subtitle: 'Prix par formule de séjour',
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _budgetOptions
                .map(
                  (budget) => _SelectionChip(
                    label: budget == null
                        ? 'Sans limite'
                        : '≤ ${_formatAmount(budget)}',
                    selected: _maxBudget == budget,
                    onTap: () => setState(() => _maxBudget = budget),
                  ),
                )
                .toList(),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(20, 10, 20, 16),
        child: SizedBox(
          height: 52,
          child: ElevatedButton.icon(
            onPressed: _isSubmitting ? null : _submit,
            icon: _isSubmitting
                ? const SizedBox(
                    width: 19,
                    height: 19,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.accent,
                    ),
                  )
                : const Icon(Icons.map_outlined),
            label: Text(
              _isSubmitting ? 'Recherche en cours...' : 'Afficher sur la carte',
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: AppColors.accent,
              disabledBackgroundColor:
                  AppColors.primary.withValues(alpha: 0.75),
              disabledForegroundColor: AppColors.accent,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              textStyle: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
      ),
    );
  }

  OutlineInputBorder _fieldBorder(Color color, {double width = 1}) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: BorderSide(color: color, width: width),
    );
  }

  static String _pricingLabel(PricingFilter pricing) {
    return switch (pricing) {
      PricingFilter.repos => 'À l’heure',
      PricingFilter.halfDay => 'Demi-journée',
      PricingFilter.courtLong => 'Court / long séjour',
    };
  }

  static String _formatAmount(double amount) {
    final value = amount.round().toString();
    final result = StringBuffer();
    for (var index = 0; index < value.length; index++) {
      if (index > 0 && (value.length - index) % 3 == 0) {
        result.write(' ');
      }
      result.write(value[index]);
    }
    return '${result.toString()} F';
  }
}

class _ModeSelector extends StatelessWidget {
  final _SearchMode mode;
  final ValueChanged<_SearchMode> onChanged;

  const _ModeSelector({required this.mode, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 46,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Expanded(
            child: _ModeButton(
              label: 'Ville ou commune',
              icon: Icons.location_city_outlined,
              selected: mode == _SearchMode.destination,
              onTap: () => onChanged(_SearchMode.destination),
            ),
          ),
          Expanded(
            child: _ModeButton(
              label: 'Près de moi',
              icon: Icons.near_me_outlined,
              selected: mode == _SearchMode.nearby,
              onTap: () => onChanged(_SearchMode.nearby),
            ),
          ),
        ],
      ),
    );
  }
}

class _ModeButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _ModeButton({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        decoration: BoxDecoration(
          color: AppColors.primary,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
            color: selected ? AppColors.accent : Colors.transparent,
            width: 1.5,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 17,
              color: selected ? AppColors.accent : AppColors.white,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: selected ? AppColors.accent : AppColors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;
  final String subtitle;

  const _SectionTitle({required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontSize: 17,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          subtitle,
          style: const TextStyle(
            color: AppColors.textSecondary,
            fontSize: 12,
          ),
        ),
      ],
    );
  }
}

class _EmptyDestinationMessage extends StatelessWidget {
  const _EmptyDestinationMessage();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: AppColors.primary.withValues(alpha: 0.2),
        ),
      ),
      child: const Row(
        children: [
          Icon(Icons.location_off_outlined, color: AppColors.primary, size: 20),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Aucune ville ou commune trouvée. Vérifiez l’orthographe.',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ChoiceTile extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _ChoiceTile({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        height: 74,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: AppColors.primary,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: selected
                ? AppColors.accent
                : AppColors.white.withValues(alpha: 0.35),
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: 25,
              color: selected ? AppColors.accent : AppColors.white,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                maxLines: 2,
                style: TextStyle(
                  color: selected ? AppColors.accent : AppColors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            if (selected)
              const Icon(
                Icons.check_circle,
                size: 18,
                color: AppColors.accent,
              ),
          ],
        ),
      ),
    );
  }
}

class _StayChoice extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _StayChoice({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        width: 156,
        height: 76,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: AppColors.primary,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: selected
                ? AppColors.accent
                : AppColors.white.withValues(alpha: 0.35),
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: 23,
              color: selected ? AppColors.accent : AppColors.white,
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Text(
                label,
                maxLines: 2,
                style: TextStyle(
                  color: selected ? AppColors.accent : AppColors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SelectionChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _SelectionChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      selectedColor: AppColors.primary,
      backgroundColor: AppColors.primary,
      side: BorderSide(
        color: selected
            ? AppColors.accent
            : AppColors.white.withValues(alpha: 0.35),
        width: selected ? 1.5 : 1,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(7)),
      labelStyle: TextStyle(
        color: selected ? AppColors.accent : AppColors.white,
        fontSize: 12,
        fontWeight: FontWeight.w700,
      ),
      showCheckmark: false,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
    );
  }
}
