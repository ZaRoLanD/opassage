import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:opassage/core/theme/app_theme.dart';
import 'package:opassage/features/profile/premium_subscriptions_provider.dart';

/// Garde les entetes classiques inchanges et marque les entetes Premium en jaune.
class OpasseurHeaderSurface extends ConsumerWidget {
  final Widget child;
  final double topSpacing;
  final double bottomSpacing;

  const OpasseurHeaderSurface({
    super.key,
    required this.child,
    this.topSpacing = 0,
    this.bottomSpacing = 0,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isPremium = ref.watch(isOpasseurPremiumProvider);
    return Container(
      width: double.infinity,
      decoration: isPremium
          ? const BoxDecoration(
              color: AppColors.accent,
              borderRadius: BorderRadius.only(
                bottomLeft: Radius.circular(22),
                bottomRight: Radius.circular(22),
              ),
            )
          : null,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (topSpacing > 0) SizedBox(height: topSpacing),
          child,
          if (bottomSpacing > 0) SizedBox(height: bottomSpacing),
        ],
      ),
    );
  }
}
