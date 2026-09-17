// ignore_for_file: invalid_annotation_target

import 'package:freezed_annotation/freezed_annotation.dart';

part 'room_search_item_dto.freezed.dart';
part 'room_search_item_dto.g.dart';

/// Mappe exactement un élément de data.content
/// de GET /rooms/search
@freezed
class RoomSearchItemDto with _$RoomSearchItemDto {
  const factory RoomSearchItemDto({
    required String roomId,
    required String roomName,
    required String establishmentId,
    required String establishmentName,
    required String establishmentType,
    int? establishmentTotalRooms,
    int? numberOfPieces,
    required String city,
    required String neighborhood,
    String? coverPhotoUrl,
    String? establishmentCoverPhotoUrl,
    String? pricingType,
    int? durationValue,
    String? startTime,
    String? endTime,
    double? weekdayPrice,
    double? weekendPrice,
    @Default([]) List<RoomSearchPricingDto> pricings,
    @Default(false) bool isExpress,
    @Default(1) int capacity,
    // L'API renvoie "latitude"/"longitude" au niveau chambre
    // (coordonnées de l'établissement parent)
    @JsonKey(name: 'latitude') double? establishmentLatitude,
    @JsonKey(name: 'longitude') double? establishmentLongitude,
  }) = _RoomSearchItemDto;

  factory RoomSearchItemDto.fromJson(Map<String, dynamic> json) =>
      _$RoomSearchItemDtoFromJson(_normalizeRoomSearchJson(json));
}

Map<String, dynamic> _normalizeRoomSearchJson(Map<String, dynamic> json) {
  final roomId = _textValue(json['roomId']);
  final establishmentId = _textValue(json['establishmentId']);
  if (roomId == null || establishmentId == null) {
    throw const FormatException(
        'Identifiant de chambre ou établissement absent');
  }

  final rawPricings = json['pricings'];
  final pricings = rawPricings is List
      ? rawPricings
          .whereType<Map>()
          .map((item) => _normalizePricing(Map<String, dynamic>.from(item)))
          .whereType<Map<String, dynamic>>()
          .toList(growable: false)
      : const <Map<String, dynamic>>[];

  return <String, dynamic>{
    ...json,
    'roomId': roomId,
    'roomName': _textValue(json['roomName']) ?? 'Chambre',
    'establishmentId': establishmentId,
    'establishmentName':
        _textValue(json['establishmentName']) ?? 'Établissement',
    'establishmentType': _textValue(json['establishmentType']) ?? 'HOTEL',
    'establishmentTotalRooms': _intValue(json['establishmentTotalRooms']),
    'numberOfPieces': _intValue(json['numberOfPieces']),
    'city': _textValue(json['city']) ?? '',
    'neighborhood': _textValue(json['neighborhood']) ?? '',
    'coverPhotoUrl': _textValue(json['coverPhotoUrl']),
    'establishmentCoverPhotoUrl':
        _textValue(json['establishmentCoverPhotoUrl']),
    'pricingType': _textValue(json['pricingType']),
    'durationValue': _intValue(json['durationValue']),
    'startTime': _textValue(json['startTime']),
    'endTime': _textValue(json['endTime']),
    'weekdayPrice': _doubleValue(json['weekdayPrice']),
    'weekendPrice': _doubleValue(json['weekendPrice']),
    'pricings': pricings,
    'isExpress': _boolValue(json['isExpress']) ?? false,
    'capacity': _intValue(json['capacity']) ?? 1,
    'latitude': _doubleValue(json['latitude']),
    'longitude': _doubleValue(json['longitude']),
  };
}

Map<String, dynamic>? _normalizePricing(Map<String, dynamic> json) {
  final pricingType = _textValue(json['pricingType']);
  final weekdayPrice = _doubleValue(json['weekdayPrice']);
  final weekendPrice = _doubleValue(json['weekendPrice']);
  if (pricingType == null || (weekdayPrice == null && weekendPrice == null)) {
    return null;
  }

  return <String, dynamic>{
    ...json,
    'pricingType': pricingType,
    'durationValue': _intValue(json['durationValue']) ?? 1,
    'startTime': _textValue(json['startTime']),
    'endTime': _textValue(json['endTime']),
    'weekdayPrice': weekdayPrice ?? weekendPrice,
    'weekendPrice': weekendPrice ?? weekdayPrice,
  };
}

String? _textValue(Object? value) {
  if (value == null) return null;
  final text = value.toString().trim();
  return text.isEmpty ? null : text;
}

double? _doubleValue(Object? value) {
  if (value is num) return value.toDouble();
  return double.tryParse(value?.toString().trim() ?? '');
}

int? _intValue(Object? value) {
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString().trim() ?? '');
}

bool? _boolValue(Object? value) {
  if (value is bool) return value;
  return switch (value?.toString().trim().toLowerCase()) {
    'true' || '1' => true,
    'false' || '0' => false,
    _ => null,
  };
}

class RoomSearchPricingDto {
  final String pricingType;
  final int durationValue;
  final String? startTime;
  final String? endTime;
  final double weekdayPrice;
  final double weekendPrice;

  const RoomSearchPricingDto({
    required this.pricingType,
    required this.durationValue,
    this.startTime,
    this.endTime,
    required this.weekdayPrice,
    required this.weekendPrice,
  });

  factory RoomSearchPricingDto.fromJson(Map<String, dynamic> json) =>
      RoomSearchPricingDto(
        pricingType: json['pricingType'] as String,
        durationValue: (json['durationValue'] as num).toInt(),
        startTime: json['startTime'] as String?,
        endTime: json['endTime'] as String?,
        weekdayPrice: (json['weekdayPrice'] as num).toDouble(),
        weekendPrice: (json['weekendPrice'] as num).toDouble(),
      );

  Map<String, dynamic> toJson() => {
        'pricingType': pricingType,
        'durationValue': durationValue,
        'startTime': startTime,
        'endTime': endTime,
        'weekdayPrice': weekdayPrice,
        'weekendPrice': weekendPrice,
      };
}

/// Page paginée retournée par l'API
@freezed
class RoomSearchPageDto with _$RoomSearchPageDto {
  const factory RoomSearchPageDto({
    @Default([]) List<RoomSearchItemDto> content,
    @Default(0) int totalElements,
    @Default(0) int totalPages,
    @Default(true) bool first,
    @Default(true) bool last,
    @Default(0) int number,
    @Default(10) int size,
  }) = _RoomSearchPageDto;

  factory RoomSearchPageDto.fromJson(Map<String, dynamic> json) =>
      _$RoomSearchPageDtoFromJson(json);
}
