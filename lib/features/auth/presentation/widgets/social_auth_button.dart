import 'package:flutter/material.dart';

class SocialAuthButton extends StatelessWidget {
  final String semanticLabel;
  final String assetPath;
  final VoidCallback? onPressed;
  final double size;
  final double iconSize;

  const SocialAuthButton({
    super.key,
    required this.semanticLabel,
    required this.assetPath,
    required this.onPressed,
    this.size = 56,
    this.iconSize = 28,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semanticLabel,
      child: IconButton.filled(
        tooltip: semanticLabel,
        onPressed: onPressed,
        style: IconButton.styleFrom(
          backgroundColor: Colors.white,
          fixedSize: Size.square(size),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
        icon: ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: Image.asset(assetPath, width: iconSize, height: iconSize),
        ),
      ),
    );
  }
}
