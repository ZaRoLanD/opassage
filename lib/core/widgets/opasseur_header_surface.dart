import 'package:flutter/material.dart';

/// Conserve l'espacement de l'entete sans couleur liee a l'abonnement.
class OpasseurHeaderSurface extends StatelessWidget {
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
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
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
