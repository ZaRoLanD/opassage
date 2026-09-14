import 'package:opassage/features/favorites/data/datasource/favorite_remote_datasource.dart';
import 'package:opassage/features/home/domain/models/home_room.dart';

class FavoriteRepository {
  final FavoriteRemoteDatasource _datasource;

  FavoriteRepository(this._datasource);

  Future<List<HomeRoom>> getFavorites() async {
    final dtos = await _datasource.getFavorites();

    return dtos
        .map((dto) => HomeRoom(
              roomId: dto.roomId,
              roomName: dto.roomName,
              establishmentId: dto.establishmentId,
              establishmentName: dto.establishmentName,
              establishmentType: dto.establishmentType,
              city: dto.city,
              neighborhood: dto.neighborhood,
              coverPhotoUrl: dto.coverPhotoUrl,
              establishmentCoverPhotoUrl: dto.establishmentCoverPhotoUrl,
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
        .toList(growable: false);
  }

  Future<bool> isFavorite(String roomId) => _datasource.isFavorite(roomId);

  Future<void> addFavorite(String roomId) => _datasource.addFavorite(roomId);

  Future<void> removeFavorite(String roomId) =>
      _datasource.removeFavorite(roomId);
}
