/// Modèles domaine pour le détail d'une chambre.
library;

class RoomDetail {
  final String id;
  final String establishmentId;
  final String? establishmentName;
  final String? establishmentType;
  final String? establishmentDescription;
  final String? city;
  final String? neighborhood;
  final double? latitude;
  final double? longitude;
  final String name;
  final String? description;
  final int capacity;
  final int? numberOfPieces;
  final int quantity;
  final bool isExpress;
  final bool isAvailable;
  final int accessBeforeMinutes;
  final int cancellationBeforeMinutes;
  final List<RoomPhoto> photos;
  final List<RoomPricing> pricings;
  final List<RoomFeature> features;
  final List<RoomFeature> establishmentFeatures;

  const RoomDetail({
    required this.id,
    required this.establishmentId,
    this.establishmentName,
    this.establishmentType,
    this.establishmentDescription,
    this.city,
    this.neighborhood,
    this.latitude,
    this.longitude,
    required this.name,
    this.description,
    this.capacity = 1,
    this.numberOfPieces,
    this.quantity = 1,
    this.isExpress = false,
    this.isAvailable = true,
    this.accessBeforeMinutes = 0,
    this.cancellationBeforeMinutes = 0,
    this.photos = const [],
    this.pricings = const [],
    this.features = const [],
    this.establishmentFeatures = const [],
  });

  List<RoomPhoto> get sortedPhotos {
    final copy = [...photos];
    copy.sort((a, b) => a.displayOrder.compareTo(b.displayOrder));
    return copy;
  }

  List<RoomPricing> get sortedPricings {
    final copy = [...pricings];
    copy.sort((a, b) {
      final typeCompare = a.pricingType.compareTo(b.pricingType);
      if (typeCompare != 0) return typeCompare;
      final startCompare = (a.startTime ?? '').compareTo(b.startTime ?? '');
      if (startCompare != 0) return startCompare;
      return a.durationValue.compareTo(b.durationValue);
    });
    return copy;
  }

  /// Conserve uniquement les types tarifaires du parcours de recherche.
  /// Une ouverture directe de la chambre passe une liste vide et continue
  /// donc d'afficher l'ensemble des tarifs disponibles.
  List<RoomPricing> pricingsForTypes(Iterable<String> types) {
    final allowedTypes = types.toSet();
    if (allowedTypes.isEmpty) return sortedPricings;
    return sortedPricings
        .where((pricing) => allowedTypes.contains(pricing.pricingType))
        .toList(growable: false);
  }

  Map<String, List<RoomFeature>> get featuresByCategory {
    final map = <String, List<RoomFeature>>{};
    for (final f in features) {
      map.putIfAbsent(f.categoryName, () => []).add(f);
    }
    return map;
  }

  Map<String, List<RoomFeature>> get establishmentFeaturesByCategory {
    final map = <String, List<RoomFeature>>{};
    for (final feature in establishmentFeatures) {
      map.putIfAbsent(feature.categoryName, () => []).add(feature);
    }
    return map;
  }

  String get locationLabel {
    final parts = [
      if (city != null && city!.trim().isNotEmpty) city!.trim(),
      if (neighborhood != null && neighborhood!.trim().isNotEmpty)
        neighborhood!.trim(),
    ];
    return parts.join(', ');
  }

  String get accessLabel {
    if (accessBeforeMinutes <= 0) return 'Sur réservation';
    if (accessBeforeMinutes >= 60) {
      return '${accessBeforeMinutes ~/ 60}h avant';
    }
    return '$accessBeforeMinutes min avant';
  }

  String get cancellationLabel {
    if (cancellationBeforeMinutes <= 0) {
      return "Jusqu'à l'heure d'arrivée";
    }
    if (cancellationBeforeMinutes >= 60) {
      return '${cancellationBeforeMinutes ~/ 60}h avant';
    }
    return '$cancellationBeforeMinutes min avant';
  }
}

class RoomPhoto {
  final String id;
  final String photoUrl;
  final int displayOrder;

  const RoomPhoto({
    required this.id,
    required this.photoUrl,
    this.displayOrder = 0,
  });
}

class RoomPricing {
  final String id;
  final String pricingType;
  final int durationValue;
  final String? startTime;
  final String? endTime;
  final double weekdayPrice;
  final double weekendPrice;
  final int cancellationBeforeMinutes;

  const RoomPricing({
    required this.id,
    required this.pricingType,
    this.durationValue = 1,
    this.startTime,
    this.endTime,
    this.weekdayPrice = 0,
    this.weekendPrice = 0,
    this.cancellationBeforeMinutes = 15,
  });

  bool get isHalfDay => pricingType == 'HALF_DAY';
  bool get isRepos => pricingType == 'REPOS';
  bool get isNightlyStay =>
      pricingType == 'SHORT_STAY' || pricingType == 'LONG_STAY';

  String? get timeRangeLabel {
    if (startTime == null || endTime == null) {
      return isHalfDay ? '08h - 14h' : null;
    }
    return '${_shortTime(startTime!)} - ${_shortTime(endTime!)}';
  }

  String get typeLabel {
    switch (pricingType) {
      case 'SHORT_STAY':
        return 'Court séjour';
      case 'LONG_STAY':
        return 'Long séjour';
      case 'REPOS':
        return 'Repos';
      case 'HALF_DAY':
        return 'Demi-journée';
      default:
        return pricingType;
    }
  }

  String get durationLabel {
    if (isHalfDay) return timeRangeLabel ?? '08h - 14h';
    if (isRepos) {
      return '$durationValue heure${durationValue > 1 ? 's' : ''}';
    }
    if (isNightlyStay) {
      return '$durationValue nuitée${durationValue > 1 ? 's' : ''}';
    }
    if (durationValue <= 1) return 'Prix / 1 nuitée';
    if (durationValue == 7) return "Prix à partir d'1 semaine";
    return 'Prix à partir de $durationValue nuitées';
  }

  String get weekdayPriceLine => '$durationLabel => $weekdayLabel';
  String get weekendPriceLine => '$durationLabel => $weekendLabel';

  String formatPrice(double price) {
    final s = price.round().toString();
    final buf = StringBuffer();
    for (int i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) buf.write(' ');
      buf.write(s[i]);
    }
    return '${buf.toString()} FCFA';
  }

  String get weekdayLabel => formatPrice(weekdayPrice);
  String get weekendLabel => formatPrice(weekendPrice);

  String get cancellationLabel {
    final minutes = cancellationBeforeMinutes;
    if (minutes <= 0) return "Jusqu'à l'heure d'arrivée";
    if (minutes % 1440 == 0) {
      final days = minutes ~/ 1440;
      return '$days jour${days > 1 ? 's' : ''} avant';
    }
    if (minutes % 60 == 0) {
      final hours = minutes ~/ 60;
      return '$hours heure${hours > 1 ? 's' : ''} avant';
    }
    return '$minutes min avant';
  }

  static String _shortTime(String value) {
    final parts = value.split(':');
    if (parts.length < 2) return value;
    final hour = parts[0].padLeft(2, '0');
    final minute = parts[1].padLeft(2, '0');
    return minute == '00' ? '${hour}h' : '${hour}h$minute';
  }
}

class RoomFeature {
  final String featureName;
  final String categoryName;
  final String? featureOptionValue;
  final String? customValue;

  const RoomFeature({
    required this.featureName,
    required this.categoryName,
    this.featureOptionValue,
    this.customValue,
  });

  String get chipLabel {
    final v = featureOptionValue;
    if (v != null && v.isNotEmpty && v != 'true' && v != '1') {
      return '$v $featureName';
    }
    return featureName;
  }

  String get detailLabel {
    final c = customValue;
    if (c != null && c.isNotEmpty) return '$featureName : $c';
    return chipLabel;
  }
}
