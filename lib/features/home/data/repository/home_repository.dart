import 'package:opassage/core/cache/timed_memory_cache.dart';
import 'package:opassage/features/home/data/datasource/home_remote_datasource.dart';
import 'package:opassage/features/home/domain/models/home_promotion.dart';
import 'package:opassage/features/home/domain/models/home_room.dart';

class HomeRepository {
  final HomeRemoteDatasource _datasource;
  final _promotionsCache = TimedMemoryCache<String, List<HomePromotion>>(
    ttl: const Duration(minutes: 2),
    maxEntries: 4,
  );
  final _promotedRoomsCache = TimedMemoryCache<int, List<HomeRoom>>(
    ttl: const Duration(minutes: 2),
    maxEntries: 4,
  );

  HomeRepository(this._datasource);

  Future<List<HomeRoom>> getPopularRooms({
    String? city,
    String? type,
    int page = 0,
    int size = 10,
  }) async {
    final pageDto = await _datasource.searchRooms(
      city: city,
      type: type,
      page: page,
      size: size,
    );

    return pageDto.content
        .where((dto) => dto.pricingType == 'SHORT_STAY')
        .map((dto) => HomeRoom(
              roomId: dto.roomId,
              roomName: dto.roomName,
              establishmentId: dto.establishmentId,
              establishmentName: dto.establishmentName,
              establishmentType: dto.establishmentType,
              establishmentTotalRooms: dto.establishmentTotalRooms,
              numberOfPieces: dto.numberOfPieces,
              city: dto.city,
              neighborhood: dto.neighborhood,
              coverPhotoUrl: dto.coverPhotoUrl,
              pricingType: dto.pricingType,
              durationValue: dto.durationValue,
              startTime: dto.startTime,
              endTime: dto.endTime,
              weekdayPrice: dto.weekdayPrice,
              weekendPrice: dto.weekendPrice,
              pricings: dto.pricings
                  .map(
                    (pricing) => HomeRoomPricing(
                      pricingType: pricing.pricingType,
                      durationValue: pricing.durationValue,
                      startTime: pricing.startTime,
                      endTime: pricing.endTime,
                      weekdayPrice: pricing.weekdayPrice,
                      weekendPrice: pricing.weekendPrice,
                    ),
                  )
                  .toList(growable: false),
              isExpress: dto.isExpress,
              capacity: dto.capacity,
              establishmentLatitude: dto.establishmentLatitude,
              establishmentLongitude: dto.establishmentLongitude,
            ))
        .toList();
  }

  Future<List<HomePromotion>> getActivePromotions({
    String audience = 'OPASSEUR',
  }) async {
    return _promotionsCache.getOrLoad(
      audience,
      () async {
        final promotions = await _datasource.getActivePromotions(
          audience: audience,
        );
        return List<HomePromotion>.unmodifiable(
          promotions.map<HomePromotion>(_promotionFromJson),
        );
      },
    );
  }

  Future<List<HomeRoom>> getPromotedRooms(
      {String? type, int limit = 10}) async {
    final mappedRooms = await _promotedRoomsCache.getOrLoad(limit, () async {
      final rooms = await _datasource.getHomePromotedRooms(limit: limit);
      return List<HomeRoom>.unmodifiable(
        rooms.map<HomeRoom>(_promotionRoomFromJson),
      );
    });

    if (type == null) {
      return mappedRooms;
    }

    return mappedRooms
        .where((room) => room.establishmentType == type)
        .toList(growable: false);
  }

  HomePromotion _promotionFromJson(Map<String, dynamic> json) {
    final roomsJson = json['rooms'];
    final rooms = roomsJson is List
        ? roomsJson
            .whereType<Map<String, dynamic>>()
            .map(_promotionRoomFromJson)
            .toList(growable: false)
        : const <HomeRoom>[];

    final firstRoomJson =
        roomsJson is List && roomsJson.isNotEmpty ? roomsJson.first : null;

    return HomePromotion(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      description: json['description']?.toString(),
      imageUrl: json['imageUrl']?.toString(),
      badgeLabel: firstRoomJson is Map<String, dynamic>
          ? firstRoomJson['badgeLabel']?.toString()
          : null,
      rooms: rooms,
    );
  }

  HomeRoom _promotionRoomFromJson(Map<String, dynamic> json) {
    return HomeRoom(
      roomId: json['roomId']?.toString() ?? '',
      roomName: json['roomName']?.toString() ?? '',
      establishmentId: json['establishmentId']?.toString() ?? '',
      establishmentName: json['establishmentName']?.toString() ?? '',
      establishmentType: json['establishmentType']?.toString() ?? 'HOTEL',
      establishmentTotalRooms: _asInt(json['establishmentTotalRooms']),
      numberOfPieces: _asInt(json['numberOfPieces']),
      city: json['city']?.toString() ?? '',
      neighborhood: json['neighborhood']?.toString() ?? '',
      coverPhotoUrl: json['roomCoverPhotoUrl']?.toString(),
      pricingType: json['pricingType']?.toString(),
      durationValue: _asInt(json['durationValue']),
      startTime: json['startTime']?.toString(),
      endTime: json['endTime']?.toString(),
      weekdayPrice:
          _asDouble(json['customPrice']) ?? _asDouble(json['weekdayPrice']),
      weekendPrice: _asDouble(json['weekendPrice']),
      isExpress: false,
      capacity: _asInt(json['capacity']) ?? 1,
      establishmentLatitude: _asDouble(json['establishmentLatitude']),
      establishmentLongitude: _asDouble(json['establishmentLongitude']),
    );
  }

  int? _asInt(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '');
  }

  double? _asDouble(Object? value) {
    if (value is double) return value;
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '');
  }
}
