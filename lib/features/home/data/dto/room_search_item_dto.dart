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
    required String city,
    required String neighborhood,
    String? coverPhotoUrl,
    String? pricingType,
    double? weekdayPrice,
    double? weekendPrice,
    @Default(false) bool isExpress,
    @Default(1) int capacity,
    // L'API renvoie "latitude"/"longitude" au niveau chambre
    // (coordonnées de l'établissement parent)
    @JsonKey(name: 'latitude') double? establishmentLatitude,
    @JsonKey(name: 'longitude') double? establishmentLongitude,
  }) = _RoomSearchItemDto;

  factory RoomSearchItemDto.fromJson(Map<String, dynamic> json) =>
      _$RoomSearchItemDtoFromJson(json);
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