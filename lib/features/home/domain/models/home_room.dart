/// Modèle domaine représentant une chambre affichée sur la Home.
/// Ne dépend pas du JSON — découplé du DTO.
class HomeRoom {
  final String roomId;
  final String roomName;
  final String establishmentId;
  final String establishmentName;
  final String establishmentType;
  final int? establishmentTotalRooms;
  final int? numberOfPieces;
  final String city;
  final String neighborhood;
  final String? coverPhotoUrl;
  final String? establishmentCoverPhotoUrl;
  final String? pricingType;
  final int? durationValue;
  final String? startTime;
  final String? endTime;
  final double? weekdayPrice;
  final double? weekendPrice;
  final List<HomeRoomPricing> pricings;
  final bool isExpress;
  final int capacity;
  final double? establishmentLatitude;
  final double? establishmentLongitude;
  final double? averageRating;
  final int reviewCount;

  const HomeRoom({
    required this.roomId,
    required this.roomName,
    required this.establishmentId,
    required this.establishmentName,
    required this.establishmentType,
    this.establishmentTotalRooms,
    this.numberOfPieces,
    required this.city,
    required this.neighborhood,
    this.coverPhotoUrl,
    this.establishmentCoverPhotoUrl,
    this.pricingType,
    this.durationValue,
    this.startTime,
    this.endTime,
    this.weekdayPrice,
    this.weekendPrice,
    this.pricings = const [],
    this.isExpress = false,
    this.capacity = 1,
    this.establishmentLatitude,
    this.establishmentLongitude,
    this.averageRating,
    this.reviewCount = 0,
  });

  /// Prix affiché — toujours weekdayPrice pour SHORT_STAY
  double? get displayPrice => weekdayPrice;

  bool get isRepos => pricingType == 'REPOS';
  bool get isHalfDay => pricingType == 'HALF_DAY';
  bool get isNightlyStay =>
      pricingType == 'SHORT_STAY' || pricingType == 'LONG_STAY';

  HomeRoomPricing? pricingForTypes(List<String> pricingTypes) {
    final matches = pricings
        .where((pricing) => pricingTypes.contains(pricing.pricingType))
        .toList()
      ..sort(HomeRoomPricing.compareDisplayOrder);
    if (matches.isNotEmpty) return matches.first;
    if (pricingTypes.contains(pricingType) && weekdayPrice != null) {
      return HomeRoomPricing(
        pricingType: pricingType!,
        durationValue: durationValue ?? 1,
        startTime: startTime,
        endTime: endTime,
        weekdayPrice: weekdayPrice!,
        weekendPrice: weekendPrice ?? weekdayPrice!,
      );
    }
    return null;
  }

  HomeRoom withPricing(HomeRoomPricing pricing) => HomeRoom(
        roomId: roomId,
        roomName: roomName,
        establishmentId: establishmentId,
        establishmentName: establishmentName,
        establishmentType: establishmentType,
        establishmentTotalRooms: establishmentTotalRooms,
        numberOfPieces: numberOfPieces,
        city: city,
        neighborhood: neighborhood,
        coverPhotoUrl: coverPhotoUrl,
        establishmentCoverPhotoUrl: establishmentCoverPhotoUrl,
        pricingType: pricing.pricingType,
        durationValue: pricing.durationValue,
        startTime: pricing.startTime,
        endTime: pricing.endTime,
        weekdayPrice: pricing.weekdayPrice,
        weekendPrice: pricing.weekendPrice,
        pricings: pricings,
        isExpress: isExpress,
        capacity: capacity,
        establishmentLatitude: establishmentLatitude,
        establishmentLongitude: establishmentLongitude,
        averageRating: averageRating,
        reviewCount: reviewCount,
      );

  String? get timeRangeLabel {
    if (startTime == null || endTime == null) return null;
    return '${_shortTime(startTime!)} - ${_shortTime(endTime!)}';
  }

  String get durationLabel {
    final value = durationValue ?? 1;
    if (isHalfDay) return timeRangeLabel ?? '08h - 14h';
    if (isRepos) return '${value}h';
    if (isNightlyStay) return '$value nuit${value > 1 ? 's' : ''}';
    return '$value';
  }

  String get weekdayPriceLabel => _formatPrice(weekdayPrice);
  String get weekendPriceLabel => _formatPrice(weekendPrice);

  String get mapPriceLabel {
    if (weekdayPrice == null) return '';
    if (isRepos) return '$weekdayPriceLabel / h';
    if (isNightlyStay) return '$weekdayPriceLabel / nuit';
    if (isHalfDay) {
      return '${timeRangeLabel ?? '08h - 14h'} / $weekdayPriceLabel';
    }
    return weekdayPriceLabel;
  }

  String get cardPriceLabel {
    if (weekdayPrice == null) return '';
    if (isRepos) return '$weekdayPriceLabel / heure';
    if (isHalfDay) {
      return '$weekdayPriceLabel / ${timeRangeLabel ?? '08h - 14h'}';
    }
    return '$weekdayPriceLabel / nuit';
  }

  String get weekdayPriceLine => '$durationLabel => $weekdayPriceLabel';
  String get weekendPriceLine => '$durationLabel => $weekendPriceLabel';

  /// Label du type d'établissement en français
  String get typeLabel =>
      establishmentType == 'HOTEL' ? 'Hôtel' : 'Résidence meublée';

  /// Remplace localhost par l'IP réelle du backend
  /// pour que les images fonctionnent sur téléphone physique
  String? coverPhotoUrlFor(String baseUrl) {
    if (coverPhotoUrl == null) return null;
    return coverPhotoUrl!.replaceFirst(
      RegExp(r'http://localhost:\d+'),
      baseUrl,
    );
  }

  static String _formatPrice(double? price) {
    if (price == null) return '';
    final s = price.round().toString();
    final buf = StringBuffer();
    for (int i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) buf.write(' ');
      buf.write(s[i]);
    }
    return '${buf.toString()} FCFA';
  }

  static String _shortTime(String value) {
    final parts = value.split(':');
    if (parts.length < 2) return value;
    final hour = parts[0].padLeft(2, '0');
    final minute = parts[1].padLeft(2, '0');
    return minute == '00' ? '${hour}h' : '${hour}h$minute';
  }
}

class HomeRoomPricing {
  final String pricingType;
  final int durationValue;
  final String? startTime;
  final String? endTime;
  final double weekdayPrice;
  final double weekendPrice;

  const HomeRoomPricing({
    required this.pricingType,
    required this.durationValue,
    this.startTime,
    this.endTime,
    required this.weekdayPrice,
    required this.weekendPrice,
  });

  static int compareDisplayOrder(HomeRoomPricing a, HomeRoomPricing b) {
    final priceCompare = a.weekdayPrice.compareTo(b.weekdayPrice);
    if (priceCompare != 0) return priceCompare;
    final durationCompare = a.durationValue.compareTo(b.durationValue);
    if (durationCompare != 0) return durationCompare;
    return (a.startTime ?? '').compareTo(b.startTime ?? '');
  }
}
