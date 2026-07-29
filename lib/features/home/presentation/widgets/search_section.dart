import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:opassage/core/router/app_router.dart';
import 'package:opassage/core/theme/app_theme.dart';

class SearchSection extends StatelessWidget {
  final String? selectedType;
  final ValueChanged<String?> onTypeSelected;

  const SearchSection({
    super.key,
    required this.selectedType,
    required this.onTypeSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF8E7),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Barre de recherche → ouvre SearchMapPage
            GestureDetector(
              onTap: () => context.push(AppRoutes.search),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(30),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.location_on,
                        color: AppColors.primary, size: 20),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text(
                        'Où souhaitez-vous séjourner ?',
                        style: TextStyle(
                          color: AppColors.black,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Icon(Icons.arrow_forward,
                          color: AppColors.white, size: 16),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Filtres type
            Row(
              children: [
                const Text(
                  'Ou rechercher\nselon critères',
                  style: TextStyle(
                    color: AppColors.black,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(width: 12),
                _TypeChip(
                  label: 'Hôtel',
                  icon: Icons.grid_view_rounded,
                  selected: selectedType == 'HOTEL',
                  onTap: () => onTypeSelected(
                    selectedType == 'HOTEL' ? null : 'HOTEL',
                  ),
                ),
                const SizedBox(width: 8),
                _TypeChip(
                  label: 'Résidence',
                  icon: Icons.home_outlined,
                  selected: selectedType == 'RESIDENCE_MEUBLEE',
                  onTap: () => onTypeSelected(
                    selectedType == 'RESIDENCE_MEUBLEE'
                        ? null
                        : 'RESIDENCE_MEUBLEE',
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _TypeChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _TypeChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          // Sélectionné → violet, non sélectionné → jaune
          color: selected ? const Color(0xFF520b85) : const Color(0xFFFFD200),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              color: selected ? AppColors.white : const Color(0xFF520b85),
              size: 16,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: selected ? AppColors.white : const Color(0xFF520b85),
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
