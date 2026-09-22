import 'package:opassage/core/utils/image_url.dart';
import 'package:opassage/features/room/data/datasource/room_remote_datasource.dart';
import 'package:opassage/features/room/domain/models/room_detail.dart';

class RoomRepository {
  final RoomRemoteDatasource _datasource;

  RoomRepository(this._datasource);

  Future<RoomDetail> getRoomById(String roomId) async {
    final dto = await _datasource.getRoomById(roomId);

    return RoomDetail(
      id: dto.id,
      establishmentId: dto.establishmentId,
      establishmentName: dto.establishmentName,
      establishmentType: dto.establishmentType,
      establishmentDescription: dto.establishmentDescription,
      city: dto.city,
      neighborhood: dto.neighborhood,
      latitude: dto.latitude,
      longitude: dto.longitude,
      name: dto.name,
      description: dto.description,
      capacity: dto.capacity,
      numberOfPieces: dto.numberOfPieces,
      quantity: dto.quantity,
      isExpress: dto.isExpress,
      isAvailable: dto.isAvailable,
      accessBeforeMinutes: dto.accessBeforeMinutes,
      cancellationBeforeMinutes: dto.cancellationBeforeMinutes,
      photos: dto.photos
          .map((p) => RoomPhoto(
                id: p.id,
                photoUrl: ImageUrl.resolve(p.photoUrl) ?? p.photoUrl,
                displayOrder: p.displayOrder,
              ))
          .toList(),
      pricings: dto.pricings
          .map((p) => RoomPricing(
                id: p.id,
                pricingType: p.pricingType,
                durationValue: p.durationValue,
                startTime: p.startTime,
                endTime: p.endTime,
                weekdayPrice: p.weekdayPrice,
                weekendPrice: p.weekendPrice,
                cancellationBeforeMinutes: p.cancellationBeforeMinutes,
              ))
          .toList(),
      features: dto.features
          .map((f) => RoomFeature(
                featureName: f.featureName,
                categoryName: f.categoryName,
                featureOptionValue: f.featureOptionValue,
                customValue: f.customValue,
              ))
          .toList(),
      establishmentFeatures: dto.establishmentFeatures
          .map((f) => RoomFeature(
                featureName: f.featureName,
                categoryName: f.categoryName,
                featureOptionValue: f.featureOptionValue,
                customValue: f.customValue,
              ))
          .toList(),
    );
  }
}
