// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'room_detail_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$RoomDetailDtoImpl _$$RoomDetailDtoImplFromJson(Map<String, dynamic> json) =>
    _$RoomDetailDtoImpl(
      id: json['id'] as String,
      establishmentId: json['establishmentId'] as String,
      establishmentName: json['establishmentName'] as String?,
      establishmentType: json['establishmentType'] as String?,
      establishmentDescription: json['establishmentDescription'] as String?,
      city: json['city'] as String?,
      neighborhood: json['neighborhood'] as String?,
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      name: json['name'] as String,
      description: json['description'] as String?,
      capacity: (json['capacity'] as num?)?.toInt() ?? 1,
      numberOfPieces: (json['numberOfPieces'] as num?)?.toInt(),
      quantity: (json['quantity'] as num?)?.toInt() ?? 0,
      isExpress: json['isExpress'] as bool? ?? false,
      isAvailable: json['isAvailable'] as bool? ?? true,
      accessBeforeMinutes: (json['accessBeforeMinutes'] as num?)?.toInt() ?? 0,
      cancellationBeforeMinutes:
          (json['cancellationBeforeMinutes'] as num?)?.toInt() ?? 0,
      photos: (json['photos'] as List<dynamic>?)
              ?.map((e) => RoomPhotoDto.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
      pricings: (json['pricings'] as List<dynamic>?)
              ?.map((e) => RoomPricingDto.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
      features: (json['features'] as List<dynamic>?)
              ?.map((e) => RoomFeatureDto.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
      establishmentFeatures: (json['establishmentFeatures'] as List<dynamic>?)
              ?.map((e) => RoomFeatureDto.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
    );

Map<String, dynamic> _$$RoomDetailDtoImplToJson(_$RoomDetailDtoImpl instance) =>
    <String, dynamic>{
      'id': instance.id,
      'establishmentId': instance.establishmentId,
      'establishmentName': instance.establishmentName,
      'establishmentType': instance.establishmentType,
      'establishmentDescription': instance.establishmentDescription,
      'city': instance.city,
      'neighborhood': instance.neighborhood,
      'latitude': instance.latitude,
      'longitude': instance.longitude,
      'name': instance.name,
      'description': instance.description,
      'capacity': instance.capacity,
      'numberOfPieces': instance.numberOfPieces,
      'quantity': instance.quantity,
      'isExpress': instance.isExpress,
      'isAvailable': instance.isAvailable,
      'accessBeforeMinutes': instance.accessBeforeMinutes,
      'cancellationBeforeMinutes': instance.cancellationBeforeMinutes,
      'photos': instance.photos,
      'pricings': instance.pricings,
      'features': instance.features,
      'establishmentFeatures': instance.establishmentFeatures,
    };

_$RoomPhotoDtoImpl _$$RoomPhotoDtoImplFromJson(Map<String, dynamic> json) =>
    _$RoomPhotoDtoImpl(
      id: json['id'] as String,
      photoUrl: json['photoUrl'] as String,
      displayOrder: (json['displayOrder'] as num?)?.toInt() ?? 0,
    );

Map<String, dynamic> _$$RoomPhotoDtoImplToJson(_$RoomPhotoDtoImpl instance) =>
    <String, dynamic>{
      'id': instance.id,
      'photoUrl': instance.photoUrl,
      'displayOrder': instance.displayOrder,
    };

_$RoomPricingDtoImpl _$$RoomPricingDtoImplFromJson(Map<String, dynamic> json) =>
    _$RoomPricingDtoImpl(
      id: json['id'] as String,
      pricingType: json['pricingType'] as String,
      durationValue: (json['durationValue'] as num?)?.toInt() ?? 1,
      startTime: json['startTime'] as String?,
      endTime: json['endTime'] as String?,
      weekdayPrice: (json['weekdayPrice'] as num?)?.toDouble() ?? 0,
      weekendPrice: (json['weekendPrice'] as num?)?.toDouble() ?? 0,
      cancellationBeforeMinutes:
          (json['cancellationBeforeMinutes'] as num?)?.toInt() ?? 15,
    );

Map<String, dynamic> _$$RoomPricingDtoImplToJson(
        _$RoomPricingDtoImpl instance) =>
    <String, dynamic>{
      'id': instance.id,
      'pricingType': instance.pricingType,
      'durationValue': instance.durationValue,
      'startTime': instance.startTime,
      'endTime': instance.endTime,
      'weekdayPrice': instance.weekdayPrice,
      'weekendPrice': instance.weekendPrice,
      'cancellationBeforeMinutes': instance.cancellationBeforeMinutes,
    };

_$RoomFeatureDtoImpl _$$RoomFeatureDtoImplFromJson(Map<String, dynamic> json) =>
    _$RoomFeatureDtoImpl(
      id: json['id'] as String,
      featureId: json['featureId'] as String?,
      featureName: json['featureName'] as String,
      categoryName: json['categoryName'] as String,
      featureOptionValue: json['featureOptionValue'] as String?,
      customValue: json['customValue'] as String?,
    );

Map<String, dynamic> _$$RoomFeatureDtoImplToJson(
        _$RoomFeatureDtoImpl instance) =>
    <String, dynamic>{
      'id': instance.id,
      'featureId': instance.featureId,
      'featureName': instance.featureName,
      'categoryName': instance.categoryName,
      'featureOptionValue': instance.featureOptionValue,
      'customValue': instance.customValue,
    };
