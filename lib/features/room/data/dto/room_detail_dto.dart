import 'package:freezed_annotation/freezed_annotation.dart';

part 'room_detail_dto.freezed.dart';
part 'room_detail_dto.g.dart';

@freezed
class RoomDetailDto with _$RoomDetailDto {
  const factory RoomDetailDto({
    required String id,
    required String establishmentId,
    String? establishmentName,
    String? establishmentType,
    String? establishmentDescription,
    String? city,
    String? neighborhood,
    double? latitude,
    double? longitude,
    required String name,
    String? description,
    @Default(1) int capacity,
    int? numberOfPieces,
    @Default(0) int quantity,
    @Default(false) bool isExpress,
    @Default(true) bool isAvailable,
    @Default(0) int accessBeforeMinutes,
    @Default(0) int cancellationBeforeMinutes,
    @Default([]) List<RoomPhotoDto> photos,
    @Default([]) List<RoomPricingDto> pricings,
    @Default([]) List<RoomFeatureDto> features,
    @Default([]) List<RoomFeatureDto> establishmentFeatures,
  }) = _RoomDetailDto;

  factory RoomDetailDto.fromJson(Map<String, dynamic> json) =>
      _$RoomDetailDtoFromJson(json);
}

@freezed
class RoomPhotoDto with _$RoomPhotoDto {
  const factory RoomPhotoDto({
    required String id,
    required String photoUrl,
    @Default(0) int displayOrder,
  }) = _RoomPhotoDto;

  factory RoomPhotoDto.fromJson(Map<String, dynamic> json) =>
      _$RoomPhotoDtoFromJson(json);
}

@freezed
class RoomPricingDto with _$RoomPricingDto {
  const factory RoomPricingDto({
    required String id,
    required String pricingType,
    @Default(1) int durationValue,
    String? startTime,
    String? endTime,
    @Default(0) double weekdayPrice,
    @Default(0) double weekendPrice,
    @Default(15) int cancellationBeforeMinutes,
  }) = _RoomPricingDto;

  factory RoomPricingDto.fromJson(Map<String, dynamic> json) =>
      _$RoomPricingDtoFromJson(json);
}

@freezed
class RoomFeatureDto with _$RoomFeatureDto {
  const factory RoomFeatureDto({
    required String id,
    String? featureId,
    required String featureName,
    required String categoryName,
    String? featureOptionValue,
    String? customValue,
  }) = _RoomFeatureDto;

  factory RoomFeatureDto.fromJson(Map<String, dynamic> json) =>
      _$RoomFeatureDtoFromJson(json);
}
