import 'package:opassage/core/cache/timed_memory_cache.dart';
import 'package:opassage/core/utils/image_url.dart';
import 'package:opassage/features/home/data/datasource/home_remote_datasource.dart';
import 'package:opassage/features/home/data/dto/room_search_item_dto.dart';
import 'package:opassage/features/home/domain/models/home_room.dart';
import 'package:opassage/features/search/data/datasource/search_remote_datasource.dart';
import 'package:opassage/features/search/domain/models/location.dart';

class SearchRepository {
  final SearchRemoteDatasource _datasource;
  final HomeRemoteDatasource _homeDatasource;
  final _locationsCache = TimedMemoryCache<String, List<Location>>(
    ttl: const Duration(minutes: 5),
    maxEntries: 30,
  );
  final _roomsCache = TimedMemoryCache<String, List<HomeRoom>>(
    ttl: const Duration(seconds: 45),
    maxEntries: 20,
  );

  SearchRepository(this._datasource, this._homeDatasource);

  // ── Autocomplétion ────────────────────────────

  Future<List<Location>> searchLocations(String query) async {
    final normalizedQuery = query.trim().toLowerCase();
    return _locationsCache.getOrLoad(normalizedQuery, () async {
      final dtos = await _datasource.searchLocations(normalizedQuery);
      return List<Location>.unmodifiable(
        dtos.map<Location>((dto) => Location(
              city: dto.city,
              neighborhood: dto.neighborhood,
              displayName: dto.displayName,
              latitude: dto.latitude,
              longitude: dto.longitude,
            )),
      );
    });
  }

  // ── Recherche chambres carte (tous pricingTypes) ──

  Future<List<HomeRoom>> searchRooms({
    String? city,
    String? neighborhood,
    String? type,
    int page = 0,
    int size = 100,
  }) async {
    final key = [
      city?.trim().toLowerCase() ?? '',
      neighborhood?.trim().toLowerCase() ?? '',
      type ?? '',
      page,
      size,
    ].join('|');
    return _roomsCache.getOrLoad(key, () async {
      final pageDto = await _homeDatasource.searchRooms(
        city: city,
        neighborhood: neighborhood,
        type: type,
        page: page,
        size: size,
      );
      return List<HomeRoom>.unmodifiable(
        pageDto.content.map<HomeRoom>(_toRoom),
      );
    });
  }

  // ── Toutes les chambres d'un établissement (tous pricingTypes) ──

  Future<List<HomeRoom>> getRoomsForEstablishment({
    required String establishmentId,
    required String city,
    required String neighborhood,
  }) async {
    final pageDto = await _homeDatasource.searchRooms(
      city: city,
      neighborhood: neighborhood,
      size: 100, // récupère tout
    );

    return pageDto.content
        .where((dto) => dto.establishmentId == establishmentId)
        .map(_toRoom)
        .toList();
  }

  HomeRoom _toRoom(RoomSearchItemDto dto) => HomeRoom(
        roomId: dto.roomId,
        roomName: dto.roomName,
        establishmentId: dto.establishmentId,
        establishmentName: dto.establishmentName,
        establishmentType: dto.establishmentType,
        establishmentTotalRooms: dto.establishmentTotalRooms,
        numberOfPieces: dto.numberOfPieces,
        city: dto.city,
        neighborhood: dto.neighborhood,
        coverPhotoUrl: ImageUrl.resolve(dto.coverPhotoUrl),
        establishmentCoverPhotoUrl:
            ImageUrl.resolve(dto.establishmentCoverPhotoUrl),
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
      );
}
