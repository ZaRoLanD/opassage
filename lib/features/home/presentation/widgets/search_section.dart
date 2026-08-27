import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:opassage/core/router/app_router.dart';
import 'package:opassage/core/theme/app_theme.dart';

class SearchSection extends StatelessWidget {
  final ValueChanged<String> onTypeSelected;

  const SearchSection({
    super.key,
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
                        'Rechercher près de moi',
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

            // Sur un petit ecran, les boutons passent sous le libelle afin
            // de rester entierement contenus dans la carte.
            LayoutBuilder(
              builder: (context, constraints) {
                final compact = constraints.maxWidth < 380;
                const prompt = Text(
                  'Où séjournez-vous\nselon vos critères ?',
                  style: TextStyle(
                    color: AppColors.black,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                );
                final hotel = _TypeChip(
                  label: 'Hôtel',
                  icon: Icons.grid_view_rounded,
                  onTap: () => onTypeSelected('HOTEL'),
                );
                final residence = _TypeChip(
                  label: 'Résidence',
                  icon: Icons.home_outlined,
                  onTap: () => onTypeSelected('RESIDENCE_MEUBLEE'),
                );

                if (compact) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      prompt,
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(child: hotel),
                          const SizedBox(width: 10),
                          Expanded(child: residence),
                        ],
                      ),
                    ],
                  );
                }

                return Row(
                  children: [
                    prompt,
                    const Spacer(),
                    hotel,
                    const SizedBox(width: 8),
                    residence,
                  ],
                );
              },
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
  final VoidCallback onTap;

  const _TypeChip({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: const Color(0xFF520B85),
          borderRadius: BorderRadius.circular(20),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                color: AppColors.accent,
                size: 16,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                maxLines: 1,
                style: const TextStyle(
                  color: AppColors.accent,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
