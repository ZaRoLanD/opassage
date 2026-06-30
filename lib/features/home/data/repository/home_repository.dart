import 'package:opassage/features/home/data/datasource/home_remote_datasource.dart';
import 'package:opassage/features/home/domain/models/home_room.dart';

class HomeRepository {
  final HomeRemoteDatasource _datasource;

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
              city: dto.city,
              neighborhood: dto.neighborhood,
              coverPhotoUrl: dto.coverPhotoUrl,
              pricingType: dto.pricingType,
              durationValue: dto.durationValue,
              startTime: dto.startTime,
              endTime: dto.endTime,
              weekdayPrice: dto.weekdayPrice,
              weekendPrice: dto.weekendPrice,
              isExpress: dto.isExpress,
              capacity: dto.capacity,
              establishmentLatitude: dto.establishmentLatitude,
              establishmentLongitude: dto.establishmentLongitude,
            ))
        .toList();
  }
}
