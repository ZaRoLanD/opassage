import 'package:opassage/features/home/domain/models/home_room.dart';
import 'package:opassage/features/search/domain/models/pricing_filter.dart';

/// Établissement affiché sur la carte — regroupe ses chambres.
class MapEstablishment {
  final String id;
  final String name;
  final String type;
  final int? totalRooms;
  final String city;
  final String neighborhood;
  final String? coverPhotoUrl;
  final double? latitude;
  final double? longitude;
  final List<HomeRoom> rooms;

  const MapEstablishment({
    required this.id,
    required this.name,
    required this.type,
    this.totalRooms,
    required this.city,
    required this.neighborhood,
    this.coverPhotoUrl,
    this.latitude,
    this.longitude,
    required this.rooms,
  });

  bool get hasCoordinates => latitude != null && longitude != null;

  int get roomCount =>
      totalRooms ?? rooms.map((room) => room.roomId).toSet().length;

  /// Conserve les chambres compatibles et leur tarif représentatif du filtre.
  List<HomeRoom> roomsForFilter(PricingFilter? filter) {
    if (filter == null) return rooms;
    return rooms
        .map((room) {
          final pricing = room.pricingForTypes(filter.types);
          return pricing == null ? null : room.withPricing(pricing);
        })
        .whereType<HomeRoom>()
        .toList(growable: false);
  }

  String get typeLabel => type == 'HOTEL' ? 'Hôtel' : 'Résidence meublée';

  String get typeShortLabel => type == 'HOTEL' ? 'Hôtel' : 'Résidence';

  /// Prix weekday le plus bas.
  double? get minPrice {
    final prices =
        rooms.where((r) => r.weekdayPrice != null).map((r) => r.weekdayPrice!);
    if (prices.isEmpty) return null;
    return prices.reduce((a, b) => a < b ? a : b);
  }

  HomeRoom? get representativePriceRoom {
    final pricedRooms = rooms.where((r) => r.weekdayPrice != null).toList();
    if (pricedRooms.isEmpty) return null;

    final morningHalfDayRooms = pricedRooms.where((r) {
      if (!r.isHalfDay) return false;
      final start = r.startTime;
      final end = r.endTime;
      return (start == null || start.startsWith('08:00')) &&
          (end == null || end.startsWith('14:00'));
    }).toList();

    if (morningHalfDayRooms.isNotEmpty) {
      morningHalfDayRooms
          .sort((a, b) => a.weekdayPrice!.compareTo(b.weekdayPrice!));
      return morningHalfDayRooms.first;
    }

    pricedRooms.sort((a, b) => a.weekdayPrice!.compareTo(b.weekdayPrice!));
    return pricedRooms.first;
  }

  /// Prix weekend le plus bas.
  double? get minWeekendPrice {
    final prices =
        rooms.where((r) => r.weekendPrice != null).map((r) => r.weekendPrice!);
    if (prices.isEmpty) return null;
    return prices.reduce((a, b) => a < b ? a : b);
  }

  /// Formate en "25 000 FCFA" (séparateur espace, style français)
  static String formatPrice(double? p) {
    if (p == null) return '';
    final s = p.round().toString();
    final buf = StringBuffer();
    for (int i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) buf.write(' '); // espace fine
      buf.write(s[i]);
    }
    return '${buf.toString()} FCFA';
  }

  String get minPriceLabel => formatPrice(minPrice);
  String get minWeekendPriceLabel => formatPrice(minWeekendPrice);
  String get mapPriceLabel => representativePriceRoom?.mapPriceLabel ?? '';
}
