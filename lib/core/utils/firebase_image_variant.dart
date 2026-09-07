/// Construit l'URL d'une variante produite par Firebase Resize Images.
///
/// L'extension conserve le dossier et ajoute `_LARGEURxHAUTEUR` avant
/// l'extension du fichier. Les variantes réutilisent le token de l'original,
/// ce qui permet de garder les URLs privées par token sans appel réseau
/// supplémentaire pour découvrir leur URL.
abstract final class FirebaseImageVariant {
  static const _sizes = <_VariantSize>[
    _VariantSize(200, 200),
    _VariantSize(480, 360),
    _VariantSize(960, 720),
    _VariantSize(1600, 1200),
  ];

  static final _resizedSuffix = RegExp(r'_\d+x\d+$');

  static String forDisplay(
    String originalUrl, {
    int? targetWidth,
    int? targetHeight,
  }) {
    final requestedSize = _requestedSize(targetWidth, targetHeight);
    if (requestedSize == null) return originalUrl;

    final uri = Uri.tryParse(originalUrl);
    if (uri == null || uri.host != 'firebasestorage.googleapis.com') {
      return originalUrl;
    }

    final segments = uri.pathSegments.toList(growable: false);
    final objectMarker = segments.indexOf('o');
    if (objectMarker < 0 || objectMarker + 1 != segments.length - 1) {
      return originalUrl;
    }

    final objectName = segments[objectMarker + 1];
    final slashIndex = objectName.lastIndexOf('/');
    final extensionIndex = objectName.lastIndexOf('.');
    if (extensionIndex <= slashIndex) return originalUrl;

    final name = objectName.substring(0, extensionIndex);
    if (_resizedSuffix.hasMatch(name)) return originalUrl;

    final extension = objectName.substring(extensionIndex);
    final variantObjectName = '${name}_${requestedSize.label}$extension';
    final variantSegments = [...segments];
    variantSegments[objectMarker + 1] = variantObjectName;

    return uri.replace(pathSegments: variantSegments).toString();
  }

  static _VariantSize? _requestedSize(int? width, int? height) {
    final requestedEdge = switch ((width, height)) {
      (final int width, final int height) => width > height ? width : height,
      (final int width, null) => width,
      (null, final int height) => height,
      (null, null) => null,
    };
    if (requestedEdge == null) return null;

    for (final size in _sizes) {
      if (requestedEdge <= size.longestEdge) return size;
    }
    return _sizes.last;
  }
}

class _VariantSize {
  final int width;
  final int height;

  const _VariantSize(this.width, this.height);

  int get longestEdge => width > height ? width : height;
  String get label => '${width}x$height';
}
