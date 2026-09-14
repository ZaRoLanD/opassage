// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'room_search_item_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$RoomSearchItemDtoImpl _$$RoomSearchItemDtoImplFromJson(
        Map<String, dynamic> json) =>
    _$RoomSearchItemDtoImpl(
      roomId: json['roomId'] as String,
      roomName: json['roomName'] as String,
      establishmentId: json['establishmentId'] as String,
      establishmentName: json['establishmentName'] as String,
      establishmentType: json['establishmentType'] as String,
      establishmentTotalRooms:
          (json['establishmentTotalRooms'] as num?)?.toInt(),
      numberOfPieces: (json['numberOfPieces'] as num?)?.toInt(),
      city: json['city'] as String,
      neighborhood: json['neighborhood'] as String,
      coverPhotoUrl: json['coverPhotoUrl'] as String?,
      establishmentCoverPhotoUrl: json['establishmentCoverPhotoUrl'] as String?,
      pricingType: json['pricingType'] as String?,
      durationValue: (json['durationValue'] as num?)?.toInt(),
      startTime: json['startTime'] as String?,
      endTime: json['endTime'] as String?,
      weekdayPrice: (json['weekdayPrice'] as num?)?.toDouble(),
      weekendPrice: (json['weekendPrice'] as num?)?.toDouble(),
      pricings: (json['pricings'] as List<dynamic>?)
              ?.map((e) =>
                  RoomSearchPricingDto.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
      isExpress: json['isExpress'] as bool? ?? false,
      capacity: (json['capacity'] as num?)?.toInt() ?? 1,
      establishmentLatitude: (json['latitude'] as num?)?.toDouble(),
      establishmentLongitude: (json['longitude'] as num?)?.toDouble(),
    );

Map<String, dynamic> _$$RoomSearchItemDtoImplToJson(
        _$RoomSearchItemDtoImpl instance) =>
    <String, dynamic>{
      'roomId': instance.roomId,
      'roomName': instance.roomName,
      'establishmentId': instance.establishmentId,
      'establishmentName': instance.establishmentName,
      'establishmentType': instance.establishmentType,
      'establishmentTotalRooms': instance.establishmentTotalRooms,
      'numberOfPieces': instance.numberOfPieces,
      'city': instance.city,
      'neighborhood': instance.neighborhood,
      'coverPhotoUrl': instance.coverPhotoUrl,
      'establishmentCoverPhotoUrl': instance.establishmentCoverPhotoUrl,
      'pricingType': instance.pricingType,
      'durationValue': instance.durationValue,
      'startTime': instance.startTime,
      'endTime': instance.endTime,
      'weekdayPrice': instance.weekdayPrice,
      'weekendPrice': instance.weekendPrice,
      'pricings': instance.pricings,
      'isExpress': instance.isExpress,
      'capacity': instance.capacity,
      'latitude': instance.establishmentLatitude,
      'longitude': instance.establishmentLongitude,
    };

_$RoomSearchPageDtoImpl _$$RoomSearchPageDtoImplFromJson(
        Map<String, dynamic> json) =>
    _$RoomSearchPageDtoImpl(
      content: (json['content'] as List<dynamic>?)
              ?.map(
                  (e) => RoomSearchItemDto.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
      totalElements: (json['totalElements'] as num?)?.toInt() ?? 0,
      totalPages: (json['totalPages'] as num?)?.toInt() ?? 0,
      first: json['first'] as bool? ?? true,
      last: json['last'] as bool? ?? true,
      number: (json['number'] as num?)?.toInt() ?? 0,
      size: (json['size'] as num?)?.toInt() ?? 10,
    );

Map<String, dynamic> _$$RoomSearchPageDtoImplToJson(
        _$RoomSearchPageDtoImpl instance) =>
    <String, dynamic>{
      'content': instance.content,
      'totalElements': instance.totalElements,
      'totalPages': instance.totalPages,
      'first': instance.first,
      'last': instance.last,
      'number': instance.number,
      'size': instance.size,
    };
