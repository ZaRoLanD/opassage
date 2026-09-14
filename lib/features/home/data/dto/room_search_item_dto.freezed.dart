// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'room_search_item_dto.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
    'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models');

RoomSearchItemDto _$RoomSearchItemDtoFromJson(Map<String, dynamic> json) {
  return _RoomSearchItemDto.fromJson(json);
}

/// @nodoc
mixin _$RoomSearchItemDto {
  String get roomId => throw _privateConstructorUsedError;
  String get roomName => throw _privateConstructorUsedError;
  String get establishmentId => throw _privateConstructorUsedError;
  String get establishmentName => throw _privateConstructorUsedError;
  String get establishmentType => throw _privateConstructorUsedError;
  int? get establishmentTotalRooms => throw _privateConstructorUsedError;
  int? get numberOfPieces => throw _privateConstructorUsedError;
  String get city => throw _privateConstructorUsedError;
  String get neighborhood => throw _privateConstructorUsedError;
  String? get coverPhotoUrl => throw _privateConstructorUsedError;
  String? get establishmentCoverPhotoUrl => throw _privateConstructorUsedError;
  String? get pricingType => throw _privateConstructorUsedError;
  int? get durationValue => throw _privateConstructorUsedError;
  String? get startTime => throw _privateConstructorUsedError;
  String? get endTime => throw _privateConstructorUsedError;
  double? get weekdayPrice => throw _privateConstructorUsedError;
  double? get weekendPrice => throw _privateConstructorUsedError;
  List<RoomSearchPricingDto> get pricings => throw _privateConstructorUsedError;
  bool get isExpress => throw _privateConstructorUsedError;
  int get capacity =>
      throw _privateConstructorUsedError; // L'API renvoie "latitude"/"longitude" au niveau chambre
// (coordonnées de l'établissement parent)
  @JsonKey(name: 'latitude')
  double? get establishmentLatitude => throw _privateConstructorUsedError;
  @JsonKey(name: 'longitude')
  double? get establishmentLongitude => throw _privateConstructorUsedError;

  /// Serializes this RoomSearchItemDto to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of RoomSearchItemDto
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $RoomSearchItemDtoCopyWith<RoomSearchItemDto> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $RoomSearchItemDtoCopyWith<$Res> {
  factory $RoomSearchItemDtoCopyWith(
          RoomSearchItemDto value, $Res Function(RoomSearchItemDto) then) =
      _$RoomSearchItemDtoCopyWithImpl<$Res, RoomSearchItemDto>;
  @useResult
  $Res call(
      {String roomId,
      String roomName,
      String establishmentId,
      String establishmentName,
      String establishmentType,
      int? establishmentTotalRooms,
      int? numberOfPieces,
      String city,
      String neighborhood,
      String? coverPhotoUrl,
      String? establishmentCoverPhotoUrl,
      String? pricingType,
      int? durationValue,
      String? startTime,
      String? endTime,
      double? weekdayPrice,
      double? weekendPrice,
      List<RoomSearchPricingDto> pricings,
      bool isExpress,
      int capacity,
      @JsonKey(name: 'latitude') double? establishmentLatitude,
      @JsonKey(name: 'longitude') double? establishmentLongitude});
}

/// @nodoc
class _$RoomSearchItemDtoCopyWithImpl<$Res, $Val extends RoomSearchItemDto>
    implements $RoomSearchItemDtoCopyWith<$Res> {
  _$RoomSearchItemDtoCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of RoomSearchItemDto
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? roomId = null,
    Object? roomName = null,
    Object? establishmentId = null,
    Object? establishmentName = null,
    Object? establishmentType = null,
    Object? establishmentTotalRooms = freezed,
    Object? numberOfPieces = freezed,
    Object? city = null,
    Object? neighborhood = null,
    Object? coverPhotoUrl = freezed,
    Object? establishmentCoverPhotoUrl = freezed,
    Object? pricingType = freezed,
    Object? durationValue = freezed,
    Object? startTime = freezed,
    Object? endTime = freezed,
    Object? weekdayPrice = freezed,
    Object? weekendPrice = freezed,
    Object? pricings = null,
    Object? isExpress = null,
    Object? capacity = null,
    Object? establishmentLatitude = freezed,
    Object? establishmentLongitude = freezed,
  }) {
    return _then(_value.copyWith(
      roomId: null == roomId
          ? _value.roomId
          : roomId // ignore: cast_nullable_to_non_nullable
              as String,
      roomName: null == roomName
          ? _value.roomName
          : roomName // ignore: cast_nullable_to_non_nullable
              as String,
      establishmentId: null == establishmentId
          ? _value.establishmentId
          : establishmentId // ignore: cast_nullable_to_non_nullable
              as String,
      establishmentName: null == establishmentName
          ? _value.establishmentName
          : establishmentName // ignore: cast_nullable_to_non_nullable
              as String,
      establishmentType: null == establishmentType
          ? _value.establishmentType
          : establishmentType // ignore: cast_nullable_to_non_nullable
              as String,
      establishmentTotalRooms: freezed == establishmentTotalRooms
          ? _value.establishmentTotalRooms
          : establishmentTotalRooms // ignore: cast_nullable_to_non_nullable
              as int?,
      numberOfPieces: freezed == numberOfPieces
          ? _value.numberOfPieces
          : numberOfPieces // ignore: cast_nullable_to_non_nullable
              as int?,
      city: null == city
          ? _value.city
          : city // ignore: cast_nullable_to_non_nullable
              as String,
      neighborhood: null == neighborhood
          ? _value.neighborhood
          : neighborhood // ignore: cast_nullable_to_non_nullable
              as String,
      coverPhotoUrl: freezed == coverPhotoUrl
          ? _value.coverPhotoUrl
          : coverPhotoUrl // ignore: cast_nullable_to_non_nullable
              as String?,
      establishmentCoverPhotoUrl: freezed == establishmentCoverPhotoUrl
          ? _value.establishmentCoverPhotoUrl
          : establishmentCoverPhotoUrl // ignore: cast_nullable_to_non_nullable
              as String?,
      pricingType: freezed == pricingType
          ? _value.pricingType
          : pricingType // ignore: cast_nullable_to_non_nullable
              as String?,
      durationValue: freezed == durationValue
          ? _value.durationValue
          : durationValue // ignore: cast_nullable_to_non_nullable
              as int?,
      startTime: freezed == startTime
          ? _value.startTime
          : startTime // ignore: cast_nullable_to_non_nullable
              as String?,
      endTime: freezed == endTime
          ? _value.endTime
          : endTime // ignore: cast_nullable_to_non_nullable
              as String?,
      weekdayPrice: freezed == weekdayPrice
          ? _value.weekdayPrice
          : weekdayPrice // ignore: cast_nullable_to_non_nullable
              as double?,
      weekendPrice: freezed == weekendPrice
          ? _value.weekendPrice
          : weekendPrice // ignore: cast_nullable_to_non_nullable
              as double?,
      pricings: null == pricings
          ? _value.pricings
          : pricings // ignore: cast_nullable_to_non_nullable
              as List<RoomSearchPricingDto>,
      isExpress: null == isExpress
          ? _value.isExpress
          : isExpress // ignore: cast_nullable_to_non_nullable
              as bool,
      capacity: null == capacity
          ? _value.capacity
          : capacity // ignore: cast_nullable_to_non_nullable
              as int,
      establishmentLatitude: freezed == establishmentLatitude
          ? _value.establishmentLatitude
          : establishmentLatitude // ignore: cast_nullable_to_non_nullable
              as double?,
      establishmentLongitude: freezed == establishmentLongitude
          ? _value.establishmentLongitude
          : establishmentLongitude // ignore: cast_nullable_to_non_nullable
              as double?,
    ) as $Val);
  }
}

/// @nodoc
abstract class _$$RoomSearchItemDtoImplCopyWith<$Res>
    implements $RoomSearchItemDtoCopyWith<$Res> {
  factory _$$RoomSearchItemDtoImplCopyWith(_$RoomSearchItemDtoImpl value,
          $Res Function(_$RoomSearchItemDtoImpl) then) =
      __$$RoomSearchItemDtoImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call(
      {String roomId,
      String roomName,
      String establishmentId,
      String establishmentName,
      String establishmentType,
      int? establishmentTotalRooms,
      int? numberOfPieces,
      String city,
      String neighborhood,
      String? coverPhotoUrl,
      String? establishmentCoverPhotoUrl,
      String? pricingType,
      int? durationValue,
      String? startTime,
      String? endTime,
      double? weekdayPrice,
      double? weekendPrice,
      List<RoomSearchPricingDto> pricings,
      bool isExpress,
      int capacity,
      @JsonKey(name: 'latitude') double? establishmentLatitude,
      @JsonKey(name: 'longitude') double? establishmentLongitude});
}

/// @nodoc
class __$$RoomSearchItemDtoImplCopyWithImpl<$Res>
    extends _$RoomSearchItemDtoCopyWithImpl<$Res, _$RoomSearchItemDtoImpl>
    implements _$$RoomSearchItemDtoImplCopyWith<$Res> {
  __$$RoomSearchItemDtoImplCopyWithImpl(_$RoomSearchItemDtoImpl _value,
      $Res Function(_$RoomSearchItemDtoImpl) _then)
      : super(_value, _then);

  /// Create a copy of RoomSearchItemDto
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? roomId = null,
    Object? roomName = null,
    Object? establishmentId = null,
    Object? establishmentName = null,
    Object? establishmentType = null,
    Object? establishmentTotalRooms = freezed,
    Object? numberOfPieces = freezed,
    Object? city = null,
    Object? neighborhood = null,
    Object? coverPhotoUrl = freezed,
    Object? establishmentCoverPhotoUrl = freezed,
    Object? pricingType = freezed,
    Object? durationValue = freezed,
    Object? startTime = freezed,
    Object? endTime = freezed,
    Object? weekdayPrice = freezed,
    Object? weekendPrice = freezed,
    Object? pricings = null,
    Object? isExpress = null,
    Object? capacity = null,
    Object? establishmentLatitude = freezed,
    Object? establishmentLongitude = freezed,
  }) {
    return _then(_$RoomSearchItemDtoImpl(
      roomId: null == roomId
          ? _value.roomId
          : roomId // ignore: cast_nullable_to_non_nullable
              as String,
      roomName: null == roomName
          ? _value.roomName
          : roomName // ignore: cast_nullable_to_non_nullable
              as String,
      establishmentId: null == establishmentId
          ? _value.establishmentId
          : establishmentId // ignore: cast_nullable_to_non_nullable
              as String,
      establishmentName: null == establishmentName
          ? _value.establishmentName
          : establishmentName // ignore: cast_nullable_to_non_nullable
              as String,
      establishmentType: null == establishmentType
          ? _value.establishmentType
          : establishmentType // ignore: cast_nullable_to_non_nullable
              as String,
      establishmentTotalRooms: freezed == establishmentTotalRooms
          ? _value.establishmentTotalRooms
          : establishmentTotalRooms // ignore: cast_nullable_to_non_nullable
              as int?,
      numberOfPieces: freezed == numberOfPieces
          ? _value.numberOfPieces
          : numberOfPieces // ignore: cast_nullable_to_non_nullable
              as int?,
      city: null == city
          ? _value.city
          : city // ignore: cast_nullable_to_non_nullable
              as String,
      neighborhood: null == neighborhood
          ? _value.neighborhood
          : neighborhood // ignore: cast_nullable_to_non_nullable
              as String,
      coverPhotoUrl: freezed == coverPhotoUrl
          ? _value.coverPhotoUrl
          : coverPhotoUrl // ignore: cast_nullable_to_non_nullable
              as String?,
      establishmentCoverPhotoUrl: freezed == establishmentCoverPhotoUrl
          ? _value.establishmentCoverPhotoUrl
          : establishmentCoverPhotoUrl // ignore: cast_nullable_to_non_nullable
              as String?,
      pricingType: freezed == pricingType
          ? _value.pricingType
          : pricingType // ignore: cast_nullable_to_non_nullable
              as String?,
      durationValue: freezed == durationValue
          ? _value.durationValue
          : durationValue // ignore: cast_nullable_to_non_nullable
              as int?,
      startTime: freezed == startTime
          ? _value.startTime
          : startTime // ignore: cast_nullable_to_non_nullable
              as String?,
      endTime: freezed == endTime
          ? _value.endTime
          : endTime // ignore: cast_nullable_to_non_nullable
              as String?,
      weekdayPrice: freezed == weekdayPrice
          ? _value.weekdayPrice
          : weekdayPrice // ignore: cast_nullable_to_non_nullable
              as double?,
      weekendPrice: freezed == weekendPrice
          ? _value.weekendPrice
          : weekendPrice // ignore: cast_nullable_to_non_nullable
              as double?,
      pricings: null == pricings
          ? _value._pricings
          : pricings // ignore: cast_nullable_to_non_nullable
              as List<RoomSearchPricingDto>,
      isExpress: null == isExpress
          ? _value.isExpress
          : isExpress // ignore: cast_nullable_to_non_nullable
              as bool,
      capacity: null == capacity
          ? _value.capacity
          : capacity // ignore: cast_nullable_to_non_nullable
              as int,
      establishmentLatitude: freezed == establishmentLatitude
          ? _value.establishmentLatitude
          : establishmentLatitude // ignore: cast_nullable_to_non_nullable
              as double?,
      establishmentLongitude: freezed == establishmentLongitude
          ? _value.establishmentLongitude
          : establishmentLongitude // ignore: cast_nullable_to_non_nullable
              as double?,
    ));
  }
}

/// @nodoc
@JsonSerializable()
class _$RoomSearchItemDtoImpl implements _RoomSearchItemDto {
  const _$RoomSearchItemDtoImpl(
      {required this.roomId,
      required this.roomName,
      required this.establishmentId,
      required this.establishmentName,
      required this.establishmentType,
      this.establishmentTotalRooms,
      this.numberOfPieces,
      required this.city,
      required this.neighborhood,
      this.coverPhotoUrl,
      this.establishmentCoverPhotoUrl,
      this.pricingType,
      this.durationValue,
      this.startTime,
      this.endTime,
      this.weekdayPrice,
      this.weekendPrice,
      final List<RoomSearchPricingDto> pricings = const [],
      this.isExpress = false,
      this.capacity = 1,
      @JsonKey(name: 'latitude') this.establishmentLatitude,
      @JsonKey(name: 'longitude') this.establishmentLongitude})
      : _pricings = pricings;

  factory _$RoomSearchItemDtoImpl.fromJson(Map<String, dynamic> json) =>
      _$$RoomSearchItemDtoImplFromJson(json);

  @override
  final String roomId;
  @override
  final String roomName;
  @override
  final String establishmentId;
  @override
  final String establishmentName;
  @override
  final String establishmentType;
  @override
  final int? establishmentTotalRooms;
  @override
  final int? numberOfPieces;
  @override
  final String city;
  @override
  final String neighborhood;
  @override
  final String? coverPhotoUrl;
  @override
  final String? establishmentCoverPhotoUrl;
  @override
  final String? pricingType;
  @override
  final int? durationValue;
  @override
  final String? startTime;
  @override
  final String? endTime;
  @override
  final double? weekdayPrice;
  @override
  final double? weekendPrice;
  final List<RoomSearchPricingDto> _pricings;
  @override
  @JsonKey()
  List<RoomSearchPricingDto> get pricings {
    if (_pricings is EqualUnmodifiableListView) return _pricings;
    return EqualUnmodifiableListView(_pricings);
  }

  @override
  @JsonKey()
  final bool isExpress;
  @override
  @JsonKey()
  final int capacity;
// L'API renvoie "latitude"/"longitude" au niveau chambre
// (coordonnées de l'établissement parent)
  @override
  @JsonKey(name: 'latitude')
  final double? establishmentLatitude;
  @override
  @JsonKey(name: 'longitude')
  final double? establishmentLongitude;

  @override
  String toString() {
    return 'RoomSearchItemDto(roomId: $roomId, roomName: $roomName, establishmentId: $establishmentId, establishmentName: $establishmentName, establishmentType: $establishmentType, establishmentTotalRooms: $establishmentTotalRooms, numberOfPieces: $numberOfPieces, city: $city, neighborhood: $neighborhood, coverPhotoUrl: $coverPhotoUrl, establishmentCoverPhotoUrl: $establishmentCoverPhotoUrl, pricingType: $pricingType, durationValue: $durationValue, startTime: $startTime, endTime: $endTime, weekdayPrice: $weekdayPrice, weekendPrice: $weekendPrice, pricings: $pricings, isExpress: $isExpress, capacity: $capacity, establishmentLatitude: $establishmentLatitude, establishmentLongitude: $establishmentLongitude)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$RoomSearchItemDtoImpl &&
            (identical(other.roomId, roomId) || other.roomId == roomId) &&
            (identical(other.roomName, roomName) ||
                other.roomName == roomName) &&
            (identical(other.establishmentId, establishmentId) ||
                other.establishmentId == establishmentId) &&
            (identical(other.establishmentName, establishmentName) ||
                other.establishmentName == establishmentName) &&
            (identical(other.establishmentType, establishmentType) ||
                other.establishmentType == establishmentType) &&
            (identical(
                    other.establishmentTotalRooms, establishmentTotalRooms) ||
                other.establishmentTotalRooms == establishmentTotalRooms) &&
            (identical(other.numberOfPieces, numberOfPieces) ||
                other.numberOfPieces == numberOfPieces) &&
            (identical(other.city, city) || other.city == city) &&
            (identical(other.neighborhood, neighborhood) ||
                other.neighborhood == neighborhood) &&
            (identical(other.coverPhotoUrl, coverPhotoUrl) ||
                other.coverPhotoUrl == coverPhotoUrl) &&
            (identical(other.establishmentCoverPhotoUrl,
                    establishmentCoverPhotoUrl) ||
                other.establishmentCoverPhotoUrl ==
                    establishmentCoverPhotoUrl) &&
            (identical(other.pricingType, pricingType) ||
                other.pricingType == pricingType) &&
            (identical(other.durationValue, durationValue) ||
                other.durationValue == durationValue) &&
            (identical(other.startTime, startTime) ||
                other.startTime == startTime) &&
            (identical(other.endTime, endTime) || other.endTime == endTime) &&
            (identical(other.weekdayPrice, weekdayPrice) ||
                other.weekdayPrice == weekdayPrice) &&
            (identical(other.weekendPrice, weekendPrice) ||
                other.weekendPrice == weekendPrice) &&
            const DeepCollectionEquality().equals(other._pricings, _pricings) &&
            (identical(other.isExpress, isExpress) ||
                other.isExpress == isExpress) &&
            (identical(other.capacity, capacity) ||
                other.capacity == capacity) &&
            (identical(other.establishmentLatitude, establishmentLatitude) ||
                other.establishmentLatitude == establishmentLatitude) &&
            (identical(other.establishmentLongitude, establishmentLongitude) ||
                other.establishmentLongitude == establishmentLongitude));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hashAll([
        runtimeType,
        roomId,
        roomName,
        establishmentId,
        establishmentName,
        establishmentType,
        establishmentTotalRooms,
        numberOfPieces,
        city,
        neighborhood,
        coverPhotoUrl,
        establishmentCoverPhotoUrl,
        pricingType,
        durationValue,
        startTime,
        endTime,
        weekdayPrice,
        weekendPrice,
        const DeepCollectionEquality().hash(_pricings),
        isExpress,
        capacity,
        establishmentLatitude,
        establishmentLongitude
      ]);

  /// Create a copy of RoomSearchItemDto
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$RoomSearchItemDtoImplCopyWith<_$RoomSearchItemDtoImpl> get copyWith =>
      __$$RoomSearchItemDtoImplCopyWithImpl<_$RoomSearchItemDtoImpl>(
          this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$RoomSearchItemDtoImplToJson(
      this,
    );
  }
}

abstract class _RoomSearchItemDto implements RoomSearchItemDto {
  const factory _RoomSearchItemDto(
          {required final String roomId,
          required final String roomName,
          required final String establishmentId,
          required final String establishmentName,
          required final String establishmentType,
          final int? establishmentTotalRooms,
          final int? numberOfPieces,
          required final String city,
          required final String neighborhood,
          final String? coverPhotoUrl,
          final String? establishmentCoverPhotoUrl,
          final String? pricingType,
          final int? durationValue,
          final String? startTime,
          final String? endTime,
          final double? weekdayPrice,
          final double? weekendPrice,
          final List<RoomSearchPricingDto> pricings,
          final bool isExpress,
          final int capacity,
          @JsonKey(name: 'latitude') final double? establishmentLatitude,
          @JsonKey(name: 'longitude') final double? establishmentLongitude}) =
      _$RoomSearchItemDtoImpl;

  factory _RoomSearchItemDto.fromJson(Map<String, dynamic> json) =
      _$RoomSearchItemDtoImpl.fromJson;

  @override
  String get roomId;
  @override
  String get roomName;
  @override
  String get establishmentId;
  @override
  String get establishmentName;
  @override
  String get establishmentType;
  @override
  int? get establishmentTotalRooms;
  @override
  int? get numberOfPieces;
  @override
  String get city;
  @override
  String get neighborhood;
  @override
  String? get coverPhotoUrl;
  @override
  String? get establishmentCoverPhotoUrl;
  @override
  String? get pricingType;
  @override
  int? get durationValue;
  @override
  String? get startTime;
  @override
  String? get endTime;
  @override
  double? get weekdayPrice;
  @override
  double? get weekendPrice;
  @override
  List<RoomSearchPricingDto> get pricings;
  @override
  bool get isExpress;
  @override
  int get capacity; // L'API renvoie "latitude"/"longitude" au niveau chambre
// (coordonnées de l'établissement parent)
  @override
  @JsonKey(name: 'latitude')
  double? get establishmentLatitude;
  @override
  @JsonKey(name: 'longitude')
  double? get establishmentLongitude;

  /// Create a copy of RoomSearchItemDto
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$RoomSearchItemDtoImplCopyWith<_$RoomSearchItemDtoImpl> get copyWith =>
      throw _privateConstructorUsedError;
}

RoomSearchPageDto _$RoomSearchPageDtoFromJson(Map<String, dynamic> json) {
  return _RoomSearchPageDto.fromJson(json);
}

/// @nodoc
mixin _$RoomSearchPageDto {
  List<RoomSearchItemDto> get content => throw _privateConstructorUsedError;
  int get totalElements => throw _privateConstructorUsedError;
  int get totalPages => throw _privateConstructorUsedError;
  bool get first => throw _privateConstructorUsedError;
  bool get last => throw _privateConstructorUsedError;
  int get number => throw _privateConstructorUsedError;
  int get size => throw _privateConstructorUsedError;

  /// Serializes this RoomSearchPageDto to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of RoomSearchPageDto
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $RoomSearchPageDtoCopyWith<RoomSearchPageDto> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $RoomSearchPageDtoCopyWith<$Res> {
  factory $RoomSearchPageDtoCopyWith(
          RoomSearchPageDto value, $Res Function(RoomSearchPageDto) then) =
      _$RoomSearchPageDtoCopyWithImpl<$Res, RoomSearchPageDto>;
  @useResult
  $Res call(
      {List<RoomSearchItemDto> content,
      int totalElements,
      int totalPages,
      bool first,
      bool last,
      int number,
      int size});
}

/// @nodoc
class _$RoomSearchPageDtoCopyWithImpl<$Res, $Val extends RoomSearchPageDto>
    implements $RoomSearchPageDtoCopyWith<$Res> {
  _$RoomSearchPageDtoCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of RoomSearchPageDto
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? content = null,
    Object? totalElements = null,
    Object? totalPages = null,
    Object? first = null,
    Object? last = null,
    Object? number = null,
    Object? size = null,
  }) {
    return _then(_value.copyWith(
      content: null == content
          ? _value.content
          : content // ignore: cast_nullable_to_non_nullable
              as List<RoomSearchItemDto>,
      totalElements: null == totalElements
          ? _value.totalElements
          : totalElements // ignore: cast_nullable_to_non_nullable
              as int,
      totalPages: null == totalPages
          ? _value.totalPages
          : totalPages // ignore: cast_nullable_to_non_nullable
              as int,
      first: null == first
          ? _value.first
          : first // ignore: cast_nullable_to_non_nullable
              as bool,
      last: null == last
          ? _value.last
          : last // ignore: cast_nullable_to_non_nullable
              as bool,
      number: null == number
          ? _value.number
          : number // ignore: cast_nullable_to_non_nullable
              as int,
      size: null == size
          ? _value.size
          : size // ignore: cast_nullable_to_non_nullable
              as int,
    ) as $Val);
  }
}

/// @nodoc
abstract class _$$RoomSearchPageDtoImplCopyWith<$Res>
    implements $RoomSearchPageDtoCopyWith<$Res> {
  factory _$$RoomSearchPageDtoImplCopyWith(_$RoomSearchPageDtoImpl value,
          $Res Function(_$RoomSearchPageDtoImpl) then) =
      __$$RoomSearchPageDtoImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call(
      {List<RoomSearchItemDto> content,
      int totalElements,
      int totalPages,
      bool first,
      bool last,
      int number,
      int size});
}

/// @nodoc
class __$$RoomSearchPageDtoImplCopyWithImpl<$Res>
    extends _$RoomSearchPageDtoCopyWithImpl<$Res, _$RoomSearchPageDtoImpl>
    implements _$$RoomSearchPageDtoImplCopyWith<$Res> {
  __$$RoomSearchPageDtoImplCopyWithImpl(_$RoomSearchPageDtoImpl _value,
      $Res Function(_$RoomSearchPageDtoImpl) _then)
      : super(_value, _then);

  /// Create a copy of RoomSearchPageDto
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? content = null,
    Object? totalElements = null,
    Object? totalPages = null,
    Object? first = null,
    Object? last = null,
    Object? number = null,
    Object? size = null,
  }) {
    return _then(_$RoomSearchPageDtoImpl(
      content: null == content
          ? _value._content
          : content // ignore: cast_nullable_to_non_nullable
              as List<RoomSearchItemDto>,
      totalElements: null == totalElements
          ? _value.totalElements
          : totalElements // ignore: cast_nullable_to_non_nullable
              as int,
      totalPages: null == totalPages
          ? _value.totalPages
          : totalPages // ignore: cast_nullable_to_non_nullable
              as int,
      first: null == first
          ? _value.first
          : first // ignore: cast_nullable_to_non_nullable
              as bool,
      last: null == last
          ? _value.last
          : last // ignore: cast_nullable_to_non_nullable
              as bool,
      number: null == number
          ? _value.number
          : number // ignore: cast_nullable_to_non_nullable
              as int,
      size: null == size
          ? _value.size
          : size // ignore: cast_nullable_to_non_nullable
              as int,
    ));
  }
}

/// @nodoc
@JsonSerializable()
class _$RoomSearchPageDtoImpl implements _RoomSearchPageDto {
  const _$RoomSearchPageDtoImpl(
      {final List<RoomSearchItemDto> content = const [],
      this.totalElements = 0,
      this.totalPages = 0,
      this.first = true,
      this.last = true,
      this.number = 0,
      this.size = 10})
      : _content = content;

  factory _$RoomSearchPageDtoImpl.fromJson(Map<String, dynamic> json) =>
      _$$RoomSearchPageDtoImplFromJson(json);

  final List<RoomSearchItemDto> _content;
  @override
  @JsonKey()
  List<RoomSearchItemDto> get content {
    if (_content is EqualUnmodifiableListView) return _content;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_content);
  }

  @override
  @JsonKey()
  final int totalElements;
  @override
  @JsonKey()
  final int totalPages;
  @override
  @JsonKey()
  final bool first;
  @override
  @JsonKey()
  final bool last;
  @override
  @JsonKey()
  final int number;
  @override
  @JsonKey()
  final int size;

  @override
  String toString() {
    return 'RoomSearchPageDto(content: $content, totalElements: $totalElements, totalPages: $totalPages, first: $first, last: $last, number: $number, size: $size)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$RoomSearchPageDtoImpl &&
            const DeepCollectionEquality().equals(other._content, _content) &&
            (identical(other.totalElements, totalElements) ||
                other.totalElements == totalElements) &&
            (identical(other.totalPages, totalPages) ||
                other.totalPages == totalPages) &&
            (identical(other.first, first) || other.first == first) &&
            (identical(other.last, last) || other.last == last) &&
            (identical(other.number, number) || other.number == number) &&
            (identical(other.size, size) || other.size == size));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
      runtimeType,
      const DeepCollectionEquality().hash(_content),
      totalElements,
      totalPages,
      first,
      last,
      number,
      size);

  /// Create a copy of RoomSearchPageDto
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$RoomSearchPageDtoImplCopyWith<_$RoomSearchPageDtoImpl> get copyWith =>
      __$$RoomSearchPageDtoImplCopyWithImpl<_$RoomSearchPageDtoImpl>(
          this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$RoomSearchPageDtoImplToJson(
      this,
    );
  }
}

abstract class _RoomSearchPageDto implements RoomSearchPageDto {
  const factory _RoomSearchPageDto(
      {final List<RoomSearchItemDto> content,
      final int totalElements,
      final int totalPages,
      final bool first,
      final bool last,
      final int number,
      final int size}) = _$RoomSearchPageDtoImpl;

  factory _RoomSearchPageDto.fromJson(Map<String, dynamic> json) =
      _$RoomSearchPageDtoImpl.fromJson;

  @override
  List<RoomSearchItemDto> get content;
  @override
  int get totalElements;
  @override
  int get totalPages;
  @override
  bool get first;
  @override
  bool get last;
  @override
  int get number;
  @override
  int get size;

  /// Create a copy of RoomSearchPageDto
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$RoomSearchPageDtoImplCopyWith<_$RoomSearchPageDtoImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
