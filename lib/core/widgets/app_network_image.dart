import 'dart:math' as math;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:opassage/core/utils/firebase_image_variant.dart';
import 'package:opassage/core/utils/image_url.dart';

/// Image réseau optimisée pour les listes et les pages de détail.
///
/// Elle conserve le fichier sur disque, affiche un placeholder stable et
/// limite la taille de décodage en mémoire aux dimensions réellement peintes.
class AppNetworkImage extends StatelessWidget {
  final String? imageUrl;
  final BoxFit fit;
  final double? width;
  final double? height;
  final Widget fallback;
  final Duration fadeInDuration;

  const AppNetworkImage({
    super.key,
    required this.imageUrl,
    required this.fallback,
    this.fit = BoxFit.cover,
    this.width,
    this.height,
    this.fadeInDuration = const Duration(milliseconds: 150),
  });

  @override
  Widget build(BuildContext context) {
    final resolvedUrl = ImageUrl.resolve(imageUrl);
    if (resolvedUrl == null) return fallback;

    return LayoutBuilder(
      builder: (context, constraints) {
        final pixelRatio = MediaQuery.devicePixelRatioOf(context);
        final logicalWidth = width ??
            (constraints.hasBoundedWidth ? constraints.maxWidth : null);
        final logicalHeight = height ??
            (constraints.hasBoundedHeight ? constraints.maxHeight : null);
        final cacheWidth = _pixelDimension(logicalWidth, pixelRatio);
        final cacheHeight = _pixelDimension(logicalHeight, pixelRatio);
        final optimizedUrl = FirebaseImageVariant.forDisplay(
          resolvedUrl,
          targetWidth: cacheWidth,
          targetHeight: cacheHeight,
        );

        return _cachedImage(
          url: optimizedUrl,
          originalUrl: resolvedUrl,
          width: width,
          height: height,
          cacheWidth: cacheWidth,
          cacheHeight: cacheHeight,
        );
      },
    );
  }

  Widget _cachedImage({
    required String url,
    required String originalUrl,
    required double? width,
    required double? height,
    required int? cacheWidth,
    required int? cacheHeight,
    bool allowOriginalFallback = true,
  }) {
    return CachedNetworkImage(
      imageUrl: url,
      width: width,
      height: height,
      fit: fit,
      memCacheWidth: cacheWidth,
      memCacheHeight: cacheHeight,
      maxWidthDiskCache: cacheWidth,
      maxHeightDiskCache: cacheHeight,
      fadeInDuration: fadeInDuration,
      fadeOutDuration: Duration.zero,
      useOldImageOnUrlChange: true,
      placeholder: (_, __) => fallback,
      errorWidget: (_, __, ___) {
        if (allowOriginalFallback && url != originalUrl) {
          return _cachedImage(
            url: originalUrl,
            originalUrl: originalUrl,
            width: width,
            height: height,
            cacheWidth: cacheWidth,
            cacheHeight: cacheHeight,
            allowOriginalFallback: false,
          );
        }
        return fallback;
      },
    );
  }

  int? _pixelDimension(double? logicalDimension, double pixelRatio) {
    if (logicalDimension == null || !logicalDimension.isFinite) return null;
    return math.max(1, (logicalDimension * pixelRatio).round());
  }
}
