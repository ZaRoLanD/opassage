import 'package:flutter/material.dart';
import 'package:opassage/core/theme/app_theme.dart';

class SearchMapEmptyState extends StatelessWidget {
  final VoidCallback? onModifySearch;
  final bool compact;

  const SearchMapEmptyState({
    super.key,
    this.onModifySearch,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      label: 'Aucun établissement trouvé pour cette recherche.',
      child: Material(
        color: AppColors.white,
        elevation: 5,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: EdgeInsets.all(compact ? 12 : 16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: compact ? 36 : 42,
                height: compact ? 36 : 42,
                decoration: const BoxDecoration(
                  color: AppColors.primaryLight,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.location_off_outlined,
                  color: AppColors.primary,
                  size: compact ? 20 : 23,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Aucun établissement trouvé',
                      style: TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      compact
                          ? 'Modifie ta recherche pour voir plus de résultats.'
                          : 'Essaie une autre zone, un autre budget ou une autre catégorie.',
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                        height: 1.3,
                      ),
                    ),
                    if (onModifySearch != null) ...[
                      const SizedBox(height: 8),
                      TextButton.icon(
                        onPressed: onModifySearch,
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.primary,
                          padding: EdgeInsets.zero,
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        icon: const Icon(Icons.tune, size: 17),
                        label: const Text(
                          'Modifier la recherche',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
