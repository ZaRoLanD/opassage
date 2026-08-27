import 'package:flutter/material.dart';
import 'package:opassage/core/theme/app_theme.dart';

/// Bottom nav du côté Hôte — même style que celle de l'opasseur
/// (coins arrondis, accent jaune sur l'onglet actif), onglets de la
/// maquette : Accueil, Réservations, Scanner, Wallet, Profil.
class HoteBottomNavBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;

  const HoteBottomNavBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(24),
          topRight: Radius.circular(24),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 12,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final compact = constraints.maxWidth < 380;
            final iconOnly = constraints.maxWidth < 330;
            return Padding(
              padding: EdgeInsets.symmetric(
                vertical: iconOnly ? 8 : (compact ? 10 : 14),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _NavItem(
                      icon: Icons.home_outlined,
                      label: 'Accueil',
                      selected: currentIndex == 0,
                      compact: compact,
                      iconOnly: iconOnly,
                      onTap: () => onTap(0),
                    ),
                  ),
                  Expanded(
                    child: _NavItem(
                      icon: Icons.event_note_outlined,
                      label: 'Réservations',
                      selected: currentIndex == 1,
                      compact: compact,
                      iconOnly: iconOnly,
                      onTap: () => onTap(1),
                    ),
                  ),
                  Expanded(
                    child: _NavItem(
                      icon: Icons.qr_code_scanner,
                      label: 'Scanner',
                      selected: currentIndex == 2,
                      compact: compact,
                      iconOnly: iconOnly,
                      onTap: () => onTap(2),
                    ),
                  ),
                  Expanded(
                    child: _NavItem(
                      icon: Icons.account_balance_wallet_outlined,
                      label: compact ? 'Mon\nwallet' : 'Mon wallet',
                      selected: currentIndex == 3,
                      compact: compact,
                      iconOnly: iconOnly,
                      onTap: () => onTap(3),
                    ),
                  ),
                  Expanded(
                    child: _NavItem(
                      icon: Icons.person_outline,
                      label: 'Profil',
                      selected: currentIndex == 4,
                      compact: compact,
                      iconOnly: iconOnly,
                      onTap: () => onTap(4),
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

class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final bool compact;
  final bool iconOnly;
  final VoidCallback onTap;

  const _NavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.compact,
    required this.iconOnly,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.accentDark : AppColors.primary;
    final accessibleLabel = label.replaceAll('\n', ' ');
    return Semantics(
      button: true,
      selected: selected,
      label: accessibleLabel,
      child: Tooltip(
        message: accessibleLabel,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(12),
            splashColor: AppColors.primary.withValues(alpha: 0.1),
            highlightColor: AppColors.primary.withValues(alpha: 0.05),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: 2,
                vertical: iconOnly ? 6 : 2,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, color: color, size: compact ? 24 : 26),
                  if (!iconOnly) ...[
                    SizedBox(height: compact ? 3 : 4),
                    Text(
                      label,
                      style: TextStyle(
                        color: color,
                        fontSize: compact ? 9.5 : 11,
                        height: 1.05,
                        fontWeight:
                            selected ? FontWeight.w700 : FontWeight.w500,
                      ),
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
