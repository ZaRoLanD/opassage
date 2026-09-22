// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'room_detail_dto.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
    'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models');

RoomDetailDto _$RoomDetailDtoFromJson(Map<String, dynamic> json) {
  return _RoomDetailDto.fromJson(json);
}

/// @nodoc
mixin _$RoomDetailDto {
  String get id => throw _privateConstructorUsedError;
  String get establishmentId => throw _privateConstructorUsedError;
  String? get establishmentName => throw _privateConstructorUsedError;
  String? get establishmentType => throw _privateConstructorUsedError;
  String? get establishmentDescription => throw _privateConstructorUsedError;
  String? get city => throw _privateConstructorUsedError;
  String? get neighborhood => throw _privateConstructorUsedError;
  double? get latitude => throw _privateConstructorUsedError;
  double? get longitude => throw _privateConstructorUsedError;
  String get name => throw _privateConstructorUsedError;
  String? get description => throw _privateConstructorUsedError;
  int get capacity => throw _privateConstructorUsedError;
  int? get numberOfPieces => throw _privateConstructorUsedError;
  int get quantity => throw _privateConstructorUsedError;
  bool get isExpress => throw _privateConstructorUsedError;
  bool get isAvailable => throw _privateConstructorUsedError;
  int get accessBeforeMinutes => throw _privateConstructorUsedError;
  int get cancellationBeforeMinutes => throw _privateConstructorUsedError;
  List<RoomPhotoDto> get photos => throw _privateConstructorUsedError;
  List<RoomPricingDto> get pricings => throw _privateConstructorUsedError;
  List<RoomFeatureDto> get features => throw _privateConstructorUsedError;
  List<RoomFeatureDto> get establishmentFeatures =>
      throw _privateConstructorUsedError;

  /// Serializes this RoomDetailDto to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of RoomDetailDto
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $RoomDetailDtoCopyWith<RoomDetailDto> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $RoomDetailDtoCopyWith<$Res> {
  factory $RoomDetailDtoCopyWith(
          RoomDetailDto value, $Res Function(RoomDetailDto) then) =
      _$RoomDetailDtoCopyWithImpl<$Res, RoomDetailDto>;
  @useResult
  $Res call(
      {String id,
      String establishmentId,
      String? establishmentName,
      String? establishmentType,
      String? establishmentDescription,
      String? city,
      String? neighborhood,
      double? latitude,
      double? longitude,
      String name,
      String? description,
      int capacity,
      int? numberOfPieces,
      int quantity,
      bool isExpress,
      bool isAvailable,
      int accessBeforeMinutes,
      int cancellationBeforeMinutes,
      List<RoomPhotoDto> photos,
      List<RoomPricingDto> pricings,
      List<RoomFeatureDto> features,
      List<RoomFeatureDto> establishmentFeatures});
}

/// @nodoc
class _$RoomDetailDtoCopyWithImpl<$Res, $Val extends RoomDetailDto>
    implements $RoomDetailDtoCopyWith<$Res> {
  _$RoomDetailDtoCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of RoomDetailDto
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? establishmentId = null,
    Object? establishmentName = freezed,
    Object? establishmentType = freezed,
    Object? establishmentDescription = freezed,
    Object? city = freezed,
    Object? neighborhood = freezed,
    Object? latitude = freezed,
    Object? longitude = freezed,
    Object? name = null,
    Object? description = freezed,
    Object? capacity = null,
    Object? numberOfPieces = freezed,
    Object? quantity = null,
    Object? isExpress = null,
    Object? isAvailable = null,
    Object? accessBeforeMinutes = null,
    Object? cancellationBeforeMinutes = null,
    Object? photos = null,
    Object? pricings = null,
    Object? features = null,
    Object? establishmentFeatures = null,
  }) {
    return _then(_value.copyWith(
      id: null == id
          ? _value.id
          : id // ignore: cast_nullable_to_non_nullable
              as String,
      establishmentId: null == establishmentId
          ? _value.establishmentId
          : establishmentId // ignore: cast_nullable_to_non_nullable
              as String,
      establishmentName: freezed == establishmentName
          ? _value.establishmentName
          : establishmentName // ignore: cast_nullable_to_non_nullable
              as String?,
      establishmentType: freezed == establishmentType
          ? _value.establishmentType
          : establishmentType // ignore: cast_nullable_to_non_nullable
              as String?,
      establishmentDescription: freezed == establishmentDescription
          ? _value.establishmentDescription
          : establishmentDescription // ignore: cast_nullable_to_non_nullable
              as String?,
      city: freezed == city
          ? _value.city
          : city // ignore: cast_nullable_to_non_nullable
              as String?,
      neighborhood: freezed == neighborhood
          ? _value.neighborhood
          : neighborhood // ignore: cast_nullable_to_non_nullable
              as String?,
      latitude: freezed == latitude
          ? _value.latitude
          : latitude // ignore: cast_nullable_to_non_nullable
              as double?,
      longitude: freezed == longitude
          ? _value.longitude
          : longitude // ignore: cast_nullable_to_non_nullable
              as double?,
      name: null == name
          ? _value.name
          : name // ignore: cast_nullable_to_non_nullable
              as String,
      description: freezed == description
          ? _value.description
          : description // ignore: cast_nullable_to_non_nullable
              as String?,
      capacity: null == capacity
          ? _value.capacity
          : capacity // ignore: cast_nullable_to_non_nullable
              as int,
      numberOfPieces: freezed == numberOfPieces
          ? _value.numberOfPieces
          : numberOfPieces // ignore: cast_nullable_to_non_nullable
              as int?,
      quantity: null == quantity
          ? _value.quantity
          : quantity // ignore: cast_nullable_to_non_nullable
              as int,
      isExpress: null == isExpress
          ? _value.isExpress
          : isExpress // ignore: cast_nullable_to_non_nullable
              as bool,
      isAvailable: null == isAvailable
          ? _value.isAvailable
          : isAvailable // ignore: cast_nullable_to_non_nullable
              as bool,
      accessBeforeMinutes: null == accessBeforeMinutes
          ? _value.accessBeforeMinutes
          : accessBeforeMinutes // ignore: cast_nullable_to_non_nullable
              as int,
      cancellationBeforeMinutes: null == cancellationBeforeMinutes
          ? _value.cancellationBeforeMinutes
          : cancellationBeforeMinutes // ignore: cast_nullable_to_non_nullable
              as int,
      photos: null == photos
          ? _value.photos
          : photos // ignore: cast_nullable_to_non_nullable
              as List<RoomPhotoDto>,
      pricings: null == pricings
          ? _value.pricings
          : pricings // ignore: cast_nullable_to_non_nullable
              as List<RoomPricingDto>,
      features: null == features
          ? _value.features
          : features // ignore: cast_nullable_to_non_nullable
              as List<RoomFeatureDto>,
      establishmentFeatures: null == establishmentFeatures
          ? _value.establishmentFeatures
          : establishmentFeatures // ignore: cast_nullable_to_non_nullable
              as List<RoomFeatureDto>,
    ) as $Val);
  }
}

/// @nodoc
abstract class _$$RoomDetailDtoImplCopyWith<$Res>
    implements $RoomDetailDtoCopyWith<$Res> {
  factory _$$RoomDetailDtoImplCopyWith(
          _$RoomDetailDtoImpl value, $Res Function(_$RoomDetailDtoImpl) then) =
      __$$RoomDetailDtoImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call(
      {String id,
      String establishmentId,
      String? establishmentName,
      String? establishmentType,
      String? establishmentDescription,
      String? city,
      String? neighborhood,
      double? latitude,
      double? longitude,
      String name,
      String? description,
      int capacity,
      int? numberOfPieces,
      int quantity,
      bool isExpress,
      bool isAvailable,
      int accessBeforeMinutes,
      int cancellationBeforeMinutes,
      List<RoomPhotoDto> photos,
      List<RoomPricingDto> pricings,
      List<RoomFeatureDto> features,
      List<RoomFeatureDto> establishmentFeatures});
}

/// @nodoc
class __$$RoomDetailDtoImplCopyWithImpl<$Res>
    extends _$RoomDetailDtoCopyWithImpl<$Res, _$RoomDetailDtoImpl>
    implements _$$RoomDetailDtoImplCopyWith<$Res> {
  __$$RoomDetailDtoImplCopyWithImpl(
      _$RoomDetailDtoImpl _value, $Res Function(_$RoomDetailDtoImpl) _then)
      : super(_value, _then);

  /// Create a copy of RoomDetailDto
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? establishmentId = null,
    Object? establishmentName = freezed,
    Object? establishmentType = freezed,
    Object? establishmentDescription = freezed,
    Object? city = freezed,
    Object? neighborhood = freezed,
    Object? latitude = freezed,
    Object? longitude = freezed,
    Object? name = null,
    Object? description = freezed,
    Object? capacity = null,
    Object? numberOfPieces = freezed,
    Object? quantity = null,
    Object? isExpress = null,
    Object? isAvailable = null,
    Object? accessBeforeMinutes = null,
    Object? cancellationBeforeMinutes = null,
    Object? photos = null,
    Object? pricings = null,
    Object? features = null,
    Object? establishmentFeatures = null,
  }) {
    return _then(_$RoomDetailDtoImpl(
      id: null == id
          ? _value.id
          : id // ignore: cast_nullable_to_non_nullable
              as String,
      establishmentId: null == establishmentId
          ? _value.establishmentId
          : establishmentId // ignore: cast_nullable_to_non_nullable
              as String,
      establishmentName: freezed == establishmentName
          ? _value.establishmentName
          : establishmentName // ignore: cast_nullable_to_non_nullable
              as String?,
      establishmentType: freezed == establishmentType
          ? _value.establishmentType
          : establishmentType // ignore: cast_nullable_to_non_nullable
              as String?,
      establishmentDescription: freezed == establishmentDescription
          ? _value.establishmentDescription
          : establishmentDescription // ignore: cast_nullable_to_non_nullable
              as String?,
      city: freezed == city
          ? _value.city
          : city // ignore: cast_nullable_to_non_nullable
              as String?,
      neighborhood: freezed == neighborhood
          ? _value.neighborhood
          : neighborhood // ignore: cast_nullable_to_non_nullable
              as String?,
      latitude: freezed == latitude
          ? _value.latitude
          : latitude // ignore: cast_nullable_to_non_nullable
              as double?,
      longitude: freezed == longitude
          ? _value.longitude
          : longitude // ignore: cast_nullable_to_non_nullable
              as double?,
      name: null == name
          ? _value.name
          : name // ignore: cast_nullable_to_non_nullable
              as String,
      description: freezed == description
          ? _value.description
          : description // ignore: cast_nullable_to_non_nullable
              as String?,
      capacity: null == capacity
          ? _value.capacity
          : capacity // ignore: cast_nullable_to_non_nullable
              as int,
      numberOfPieces: freezed == numberOfPieces
          ? _value.numberOfPieces
          : numberOfPieces // ignore: cast_nullable_to_non_nullable
              as int?,
      quantity: null == quantity
          ? _value.quantity
          : quantity // ignore: cast_nullable_to_non_nullable
              as int,
      isExpress: null == isExpress
          ? _value.isExpress
          : isExpress // ignore: cast_nullable_to_non_nullable
              as bool,
      isAvailable: null == isAvailable
          ? _value.isAvailable
          : isAvailable // ignore: cast_nullable_to_non_nullable
              as bool,
      accessBeforeMinutes: null == accessBeforeMinutes
          ? _value.accessBeforeMinutes
          : accessBeforeMinutes // ignore: cast_nullable_to_non_nullable
              as int,
      cancellationBeforeMinutes: null == cancellationBeforeMinutes
          ? _value.cancellationBeforeMinutes
          : cancellationBeforeMinutes // ignore: cast_nullable_to_non_nullable
              as int,
      photos: null == photos
          ? _value._photos
          : photos // ignore: cast_nullable_to_non_nullable
              as List<RoomPhotoDto>,
      pricings: null == pricings
          ? _value._pricings
          : pricings // ignore: cast_nullable_to_non_nullable
              as List<RoomPricingDto>,
      features: null == features
          ? _value._features
          : features // ignore: cast_nullable_to_non_nullable
              as List<RoomFeatureDto>,
      establishmentFeatures: null == establishmentFeatures
          ? _value._establishmentFeatures
          : establishmentFeatures // ignore: cast_nullable_to_non_nullable
              as List<RoomFeatureDto>,
    ));
  }
}

/// @nodoc
@JsonSerializable()
class _$RoomDetailDtoImpl implements _RoomDetailDto {
  const _$RoomDetailDtoImpl(
      {required this.id,
      required this.establishmentId,
      this.establishmentName,
      this.establishmentType,
      this.establishmentDescription,
      this.city,
      this.neighborhood,
      this.latitude,
      this.longitude,
      required this.name,
      this.description,
      this.capacity = 1,
      this.numberOfPieces,
      this.quantity = 0,
      this.isExpress = false,
      this.isAvailable = true,
      this.accessBeforeMinutes = 0,
      this.cancellationBeforeMinutes = 0,
      final List<RoomPhotoDto> photos = const [],
      final List<RoomPricingDto> pricings = const [],
      final List<RoomFeatureDto> features = const [],
      final List<RoomFeatureDto> establishmentFeatures = const []})
      : _photos = photos,
        _pricings = pricings,
        _features = features,
        _establishmentFeatures = establishmentFeatures;

  factory _$RoomDetailDtoImpl.fromJson(Map<String, dynamic> json) =>
      _$$RoomDetailDtoImplFromJson(json);

  @override
  final String id;
  @override
  final String establishmentId;
  @override
  final String? establishmentName;
  @override
  final String? establishmentType;
  @override
  final String? establishmentDescription;
  @override
  final String? city;
  @override
  final String? neighborhood;
  @override
  final double? latitude;
  @override
  final double? longitude;
  @override
  final String name;
  @override
  final String? description;
  @override
  @JsonKey()
  final int capacity;
  @override
  final int? numberOfPieces;
  @override
  @JsonKey()
  final int quantity;
  @override
  @JsonKey()
  final bool isExpress;
  @override
  @JsonKey()
  final bool isAvailable;
  @override
  @JsonKey()
  final int accessBeforeMinutes;
  @override
  @JsonKey()
  final int cancellationBeforeMinutes;
  final List<RoomPhotoDto> _photos;
  @override
  @JsonKey()
  List<RoomPhotoDto> get photos {
    if (_photos is EqualUnmodifiableListView) return _photos;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_photos);
  }

  final List<RoomPricingDto> _pricings;
  @override
  @JsonKey()
  List<RoomPricingDto> get pricings {
    if (_pricings is EqualUnmodifiableListView) return _pricings;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_pricings);
  }

  final List<RoomFeatureDto> _features;
  @override
  @JsonKey()
  List<RoomFeatureDto> get features {
    if (_features is EqualUnmodifiableListView) return _features;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_features);
  }

  final List<RoomFeatureDto> _establishmentFeatures;
  @override
  @JsonKey()
  List<RoomFeatureDto> get establishmentFeatures {
    if (_establishmentFeatures is EqualUnmodifiableListView)
      return _establishmentFeatures;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_establishmentFeatures);
  }

  @override
  String toString() {
    return 'RoomDetailDto(id: $id, establishmentId: $establishmentId, establishmentName: $establishmentName, establishmentType: $establishmentType, establishmentDescription: $establishmentDescription, city: $city, neighborhood: $neighborhood, latitude: $latitude, longitude: $longitude, name: $name, description: $description, capacity: $capacity, numberOfPieces: $numberOfPieces, quantity: $quantity, isExpress: $isExpress, isAvailable: $isAvailable, accessBeforeMinutes: $accessBeforeMinutes, cancellationBeforeMinutes: $cancellationBeforeMinutes, photos: $photos, pricings: $pricings, features: $features, establishmentFeatures: $establishmentFeatures)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$RoomDetailDtoImpl &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.establishmentId, establishmentId) ||
                other.establishmentId == establishmentId) &&
            (identical(other.establishmentName, establishmentName) ||
                other.establishmentName == establishmentName) &&
            (identical(other.establishmentType, establishmentType) ||
                other.establishmentType == establishmentType) &&
            (identical(
                    other.establishmentDescription, establishmentDescription) ||
                other.establishmentDescription == establishmentDescription) &&
            (identical(other.city, city) || other.city == city) &&
            (identical(other.neighborhood, neighborhood) ||
                other.neighborhood == neighborhood) &&
            (identical(other.latitude, latitude) ||
                other.latitude == latitude) &&
            (identical(other.longitude, longitude) ||
                other.longitude == longitude) &&
            (identical(other.name, name) || other.name == name) &&
            (identical(other.description, description) ||
                other.description == description) &&
            (identical(other.capacity, capacity) ||
                other.capacity == capacity) &&
            (identical(other.numberOfPieces, numberOfPieces) ||
                other.numberOfPieces == numberOfPieces) &&
            (identical(other.quantity, quantity) ||
                other.quantity == quantity) &&
            (identical(other.isExpress, isExpress) ||
                other.isExpress == isExpress) &&
            (identical(other.isAvailable, isAvailable) ||
                other.isAvailable == isAvailable) &&
            (identical(other.accessBeforeMinutes, accessBeforeMinutes) ||
                other.accessBeforeMinutes == accessBeforeMinutes) &&
            (identical(other.cancellationBeforeMinutes,
                    cancellationBeforeMinutes) ||
                other.cancellationBeforeMinutes == cancellationBeforeMinutes) &&
            const DeepCollectionEquality().equals(other._photos, _photos) &&
            const DeepCollectionEquality().equals(other._pricings, _pricings) &&
            const DeepCollectionEquality().equals(other._features, _features) &&
            const DeepCollectionEquality()
                .equals(other._establishmentFeatures, _establishmentFeatures));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hashAll([
        runtimeType,
        id,
        establishmentId,
        establishmentName,
        establishmentType,
        establishmentDescription,
        city,
        neighborhood,
        latitude,
        longitude,
        name,
        description,
        capacity,
        numberOfPieces,
        quantity,
        isExpress,
        isAvailable,
        accessBeforeMinutes,
        cancellationBeforeMinutes,
        const DeepCollectionEquality().hash(_photos),
        const DeepCollectionEquality().hash(_pricings),
        const DeepCollectionEquality().hash(_features),
        const DeepCollectionEquality().hash(_establishmentFeatures)
      ]);

  /// Create a copy of RoomDetailDto
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$RoomDetailDtoImplCopyWith<_$RoomDetailDtoImpl> get copyWith =>
      __$$RoomDetailDtoImplCopyWithImpl<_$RoomDetailDtoImpl>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$RoomDetailDtoImplToJson(
      this,
    );
  }
}

abstract class _RoomDetailDto implements RoomDetailDto {
  const factory _RoomDetailDto(
      {required final String id,
      required final String establishmentId,
      final String? establishmentName,
      final String? establishmentType,
      final String? establishmentDescription,
      final String? city,
      final String? neighborhood,
      final double? latitude,
      final double? longitude,
      required final String name,
      final String? description,
      final int capacity,
      final int? numberOfPieces,
      final int quantity,
      final bool isExpress,
      final bool isAvailable,
      final int accessBeforeMinutes,
      final int cancellationBeforeMinutes,
      final List<RoomPhotoDto> photos,
      final List<RoomPricingDto> pricings,
      final List<RoomFeatureDto> features,
      final List<RoomFeatureDto> establishmentFeatures}) = _$RoomDetailDtoImpl;

  factory _RoomDetailDto.fromJson(Map<String, dynamic> json) =
      _$RoomDetailDtoImpl.fromJson;

  @override
  String get id;
  @override
  String get establishmentId;
  @override
  String? get establishmentName;
  @override
  String? get establishmentType;
  @override
  String? get establishmentDescription;
  @override
  String? get city;
  @override
  String? get neighborhood;
  @override
  double? get latitude;
  @override
  double? get longitude;
  @override
  String get name;
  @override
  String? get description;
  @override
  int get capacity;
  @override
  int? get numberOfPieces;
  @override
  int get quantity;
  @override
  bool get isExpress;
  @override
  bool get isAvailable;
  @override
  int get accessBeforeMinutes;
  @override
  int get cancellationBeforeMinutes;
  @override
  List<RoomPhotoDto> get photos;
  @override
  List<RoomPricingDto> get pricings;
  @override
  List<RoomFeatureDto> get features;
  @override
  List<RoomFeatureDto> get establishmentFeatures;

  /// Create a copy of RoomDetailDto
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$RoomDetailDtoImplCopyWith<_$RoomDetailDtoImpl> get copyWith =>
      throw _privateConstructorUsedError;
}

RoomPhotoDto _$RoomPhotoDtoFromJson(Map<String, dynamic> json) {
  return _RoomPhotoDto.fromJson(json);
}

/// @nodoc
mixin _$RoomPhotoDto {
  String get id => throw _privateConstructorUsedError;
  String get photoUrl => throw _privateConstructorUsedError;
  int get displayOrder => throw _privateConstructorUsedError;

  /// Serializes this RoomPhotoDto to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of RoomPhotoDto
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $RoomPhotoDtoCopyWith<RoomPhotoDto> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $RoomPhotoDtoCopyWith<$Res> {
  factory $RoomPhotoDtoCopyWith(
          RoomPhotoDto value, $Res Function(RoomPhotoDto) then) =
      _$RoomPhotoDtoCopyWithImpl<$Res, RoomPhotoDto>;
  @useResult
  $Res call({String id, String photoUrl, int displayOrder});
}

/// @nodoc
class _$RoomPhotoDtoCopyWithImpl<$Res, $Val extends RoomPhotoDto>
    implements $RoomPhotoDtoCopyWith<$Res> {
  _$RoomPhotoDtoCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of RoomPhotoDto
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? photoUrl = null,
    Object? displayOrder = null,
  }) {
    return _then(_value.copyWith(
      id: null == id
          ? _value.id
          : id // ignore: cast_nullable_to_non_nullable
              as String,
      photoUrl: null == photoUrl
          ? _value.photoUrl
          : photoUrl // ignore: cast_nullable_to_non_nullable
              as String,
      displayOrder: null == displayOrder
          ? _value.displayOrder
          : displayOrder // ignore: cast_nullable_to_non_nullable
              as int,
    ) as $Val);
  }
}

/// @nodoc
abstract class _$$RoomPhotoDtoImplCopyWith<$Res>
    implements $RoomPhotoDtoCopyWith<$Res> {
  factory _$$RoomPhotoDtoImplCopyWith(
          _$RoomPhotoDtoImpl value, $Res Function(_$RoomPhotoDtoImpl) then) =
      __$$RoomPhotoDtoImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({String id, String photoUrl, int displayOrder});
}

/// @nodoc
class __$$RoomPhotoDtoImplCopyWithImpl<$Res>
    extends _$RoomPhotoDtoCopyWithImpl<$Res, _$RoomPhotoDtoImpl>
    implements _$$RoomPhotoDtoImplCopyWith<$Res> {
  __$$RoomPhotoDtoImplCopyWithImpl(
      _$RoomPhotoDtoImpl _value, $Res Function(_$RoomPhotoDtoImpl) _then)
      : super(_value, _then);

  /// Create a copy of RoomPhotoDto
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? photoUrl = null,
    Object? displayOrder = null,
  }) {
    return _then(_$RoomPhotoDtoImpl(
      id: null == id
          ? _value.id
          : id // ignore: cast_nullable_to_non_nullable
              as String,
      photoUrl: null == photoUrl
          ? _value.photoUrl
          : photoUrl // ignore: cast_nullable_to_non_nullable
              as String,
      displayOrder: null == displayOrder
          ? _value.displayOrder
          : displayOrder // ignore: cast_nullable_to_non_nullable
              as int,
    ));
  }
}

/// @nodoc
@JsonSerializable()
class _$RoomPhotoDtoImpl implements _RoomPhotoDto {
  const _$RoomPhotoDtoImpl(
      {required this.id, required this.photoUrl, this.displayOrder = 0});

  factory _$RoomPhotoDtoImpl.fromJson(Map<String, dynamic> json) =>
      _$$RoomPhotoDtoImplFromJson(json);

  @override
  final String id;
  @override
  final String photoUrl;
  @override
  @JsonKey()
  final int displayOrder;

  @override
  String toString() {
    return 'RoomPhotoDto(id: $id, photoUrl: $photoUrl, displayOrder: $displayOrder)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$RoomPhotoDtoImpl &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.photoUrl, photoUrl) ||
                other.photoUrl == photoUrl) &&
            (identical(other.displayOrder, displayOrder) ||
                other.displayOrder == displayOrder));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(runtimeType, id, photoUrl, displayOrder);

  /// Create a copy of RoomPhotoDto
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$RoomPhotoDtoImplCopyWith<_$RoomPhotoDtoImpl> get copyWith =>
      __$$RoomPhotoDtoImplCopyWithImpl<_$RoomPhotoDtoImpl>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$RoomPhotoDtoImplToJson(
      this,
    );
  }
}

abstract class _RoomPhotoDto implements RoomPhotoDto {
  const factory _RoomPhotoDto(
      {required final String id,
      required final String photoUrl,
      final int displayOrder}) = _$RoomPhotoDtoImpl;

  factory _RoomPhotoDto.fromJson(Map<String, dynamic> json) =
      _$RoomPhotoDtoImpl.fromJson;

  @override
  String get id;
  @override
  String get photoUrl;
  @override
  int get displayOrder;

  /// Create a copy of RoomPhotoDto
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$RoomPhotoDtoImplCopyWith<_$RoomPhotoDtoImpl> get copyWith =>
      throw _privateConstructorUsedError;
}

RoomPricingDto _$RoomPricingDtoFromJson(Map<String, dynamic> json) {
  return _RoomPricingDto.fromJson(json);
}

/// @nodoc
mixin _$RoomPricingDto {
  String get id => throw _privateConstructorUsedError;
  String get pricingType => throw _privateConstructorUsedError;
  int get durationValue => throw _privateConstructorUsedError;
  String? get startTime => throw _privateConstructorUsedError;
  String? get endTime => throw _privateConstructorUsedError;
  double get weekdayPrice => throw _privateConstructorUsedError;
  double get weekendPrice => throw _privateConstructorUsedError;
  int get cancellationBeforeMinutes => throw _privateConstructorUsedError;

  /// Serializes this RoomPricingDto to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of RoomPricingDto
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $RoomPricingDtoCopyWith<RoomPricingDto> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $RoomPricingDtoCopyWith<$Res> {
  factory $RoomPricingDtoCopyWith(
          RoomPricingDto value, $Res Function(RoomPricingDto) then) =
      _$RoomPricingDtoCopyWithImpl<$Res, RoomPricingDto>;
  @useResult
  $Res call(
      {String id,
      String pricingType,
      int durationValue,
      String? startTime,
      String? endTime,
      double weekdayPrice,
      double weekendPrice,
      int cancellationBeforeMinutes});
}

/// @nodoc
class _$RoomPricingDtoCopyWithImpl<$Res, $Val extends RoomPricingDto>
    implements $RoomPricingDtoCopyWith<$Res> {
  _$RoomPricingDtoCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of RoomPricingDto
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? pricingType = null,
    Object? durationValue = null,
    Object? startTime = freezed,
    Object? endTime = freezed,
    Object? weekdayPrice = null,
    Object? weekendPrice = null,
    Object? cancellationBeforeMinutes = null,
  }) {
    return _then(_value.copyWith(
      id: null == id
          ? _value.id
          : id // ignore: cast_nullable_to_non_nullable
              as String,
      pricingType: null == pricingType
          ? _value.pricingType
          : pricingType // ignore: cast_nullable_to_non_nullable
              as String,
      durationValue: null == durationValue
          ? _value.durationValue
          : durationValue // ignore: cast_nullable_to_non_nullable
              as int,
      startTime: freezed == startTime
          ? _value.startTime
          : startTime // ignore: cast_nullable_to_non_nullable
              as String?,
      endTime: freezed == endTime
          ? _value.endTime
          : endTime // ignore: cast_nullable_to_non_nullable
              as String?,
      weekdayPrice: null == weekdayPrice
          ? _value.weekdayPrice
          : weekdayPrice // ignore: cast_nullable_to_non_nullable
              as double,
      weekendPrice: null == weekendPrice
          ? _value.weekendPrice
          : weekendPrice // ignore: cast_nullable_to_non_nullable
              as double,
      cancellationBeforeMinutes: null == cancellationBeforeMinutes
          ? _value.cancellationBeforeMinutes
          : cancellationBeforeMinutes // ignore: cast_nullable_to_non_nullable
              as int,
    ) as $Val);
  }
}

/// @nodoc
abstract class _$$RoomPricingDtoImplCopyWith<$Res>
    implements $RoomPricingDtoCopyWith<$Res> {
  factory _$$RoomPricingDtoImplCopyWith(_$RoomPricingDtoImpl value,
          $Res Function(_$RoomPricingDtoImpl) then) =
      __$$RoomPricingDtoImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call(
      {String id,
      String pricingType,
      int durationValue,
      String? startTime,
      String? endTime,
      double weekdayPrice,
      double weekendPrice,
      int cancellationBeforeMinutes});
}

/// @nodoc
class __$$RoomPricingDtoImplCopyWithImpl<$Res>
    extends _$RoomPricingDtoCopyWithImpl<$Res, _$RoomPricingDtoImpl>
    implements _$$RoomPricingDtoImplCopyWith<$Res> {
  __$$RoomPricingDtoImplCopyWithImpl(
      _$RoomPricingDtoImpl _value, $Res Function(_$RoomPricingDtoImpl) _then)
      : super(_value, _then);

  /// Create a copy of RoomPricingDto
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? pricingType = null,
    Object? durationValue = null,
    Object? startTime = freezed,
    Object? endTime = freezed,
    Object? weekdayPrice = null,
    Object? weekendPrice = null,
    Object? cancellationBeforeMinutes = null,
  }) {
    return _then(_$RoomPricingDtoImpl(
      id: null == id
          ? _value.id
          : id // ignore: cast_nullable_to_non_nullable
              as String,
      pricingType: null == pricingType
          ? _value.pricingType
          : pricingType // ignore: cast_nullable_to_non_nullable
              as String,
      durationValue: null == durationValue
          ? _value.durationValue
          : durationValue // ignore: cast_nullable_to_non_nullable
              as int,
      startTime: freezed == startTime
          ? _value.startTime
          : startTime // ignore: cast_nullable_to_non_nullable
              as String?,
      endTime: freezed == endTime
          ? _value.endTime
          : endTime // ignore: cast_nullable_to_non_nullable
              as String?,
      weekdayPrice: null == weekdayPrice
          ? _value.weekdayPrice
          : weekdayPrice // ignore: cast_nullable_to_non_nullable
              as double,
      weekendPrice: null == weekendPrice
          ? _value.weekendPrice
          : weekendPrice // ignore: cast_nullable_to_non_nullable
              as double,
      cancellationBeforeMinutes: null == cancellationBeforeMinutes
          ? _value.cancellationBeforeMinutes
          : cancellationBeforeMinutes // ignore: cast_nullable_to_non_nullable
              as int,
    ));
  }
}

/// @nodoc
@JsonSerializable()
class _$RoomPricingDtoImpl implements _RoomPricingDto {
  const _$RoomPricingDtoImpl(
      {required this.id,
      required this.pricingType,
      this.durationValue = 1,
      this.startTime,
      this.endTime,
      this.weekdayPrice = 0,
      this.weekendPrice = 0,
      this.cancellationBeforeMinutes = 15});

  factory _$RoomPricingDtoImpl.fromJson(Map<String, dynamic> json) =>
      _$$RoomPricingDtoImplFromJson(json);

  @override
  final String id;
  @override
  final String pricingType;
  @override
  @JsonKey()
  final int durationValue;
  @override
  final String? startTime;
  @override
  final String? endTime;
  @override
  @JsonKey()
  final double weekdayPrice;
  @override
  @JsonKey()
  final double weekendPrice;
  @override
  @JsonKey()
  final int cancellationBeforeMinutes;

  @override
  String toString() {
    return 'RoomPricingDto(id: $id, pricingType: $pricingType, durationValue: $durationValue, startTime: $startTime, endTime: $endTime, weekdayPrice: $weekdayPrice, weekendPrice: $weekendPrice, cancellationBeforeMinutes: $cancellationBeforeMinutes)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$RoomPricingDtoImpl &&
            (identical(other.id, id) || other.id == id) &&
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
            (identical(other.cancellationBeforeMinutes,
                    cancellationBeforeMinutes) ||
                other.cancellationBeforeMinutes == cancellationBeforeMinutes));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(runtimeType, id, pricingType, durationValue,
      startTime, endTime, weekdayPrice, weekendPrice,
      cancellationBeforeMinutes);

  /// Create a copy of RoomPricingDto
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$RoomPricingDtoImplCopyWith<_$RoomPricingDtoImpl> get copyWith =>
      __$$RoomPricingDtoImplCopyWithImpl<_$RoomPricingDtoImpl>(
          this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$RoomPricingDtoImplToJson(
      this,
    );
  }
}

abstract class _RoomPricingDto implements RoomPricingDto {
  const factory _RoomPricingDto(
      {required final String id,
      required final String pricingType,
      final int durationValue,
      final String? startTime,
      final String? endTime,
      final double weekdayPrice,
      final double weekendPrice,
      final int cancellationBeforeMinutes}) = _$RoomPricingDtoImpl;

  factory _RoomPricingDto.fromJson(Map<String, dynamic> json) =
      _$RoomPricingDtoImpl.fromJson;

  @override
  String get id;
  @override
  String get pricingType;
  @override
  int get durationValue;
  @override
  String? get startTime;
  @override
  String? get endTime;
  @override
  double get weekdayPrice;
  @override
  double get weekendPrice;
  @override
  int get cancellationBeforeMinutes;

  /// Create a copy of RoomPricingDto
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$RoomPricingDtoImplCopyWith<_$RoomPricingDtoImpl> get copyWith =>
      throw _privateConstructorUsedError;
}

RoomFeatureDto _$RoomFeatureDtoFromJson(Map<String, dynamic> json) {
  return _RoomFeatureDto.fromJson(json);
}

/// @nodoc
mixin _$RoomFeatureDto {
  String get id => throw _privateConstructorUsedError;
  String? get featureId => throw _privateConstructorUsedError;
  String get featureName => throw _privateConstructorUsedError;
  String get categoryName => throw _privateConstructorUsedError;
  String? get featureOptionValue => throw _privateConstructorUsedError;
  String? get customValue => throw _privateConstructorUsedError;

  /// Serializes this RoomFeatureDto to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of RoomFeatureDto
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $RoomFeatureDtoCopyWith<RoomFeatureDto> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $RoomFeatureDtoCopyWith<$Res> {
  factory $RoomFeatureDtoCopyWith(
          RoomFeatureDto value, $Res Function(RoomFeatureDto) then) =
      _$RoomFeatureDtoCopyWithImpl<$Res, RoomFeatureDto>;
  @useResult
  $Res call(
      {String id,
      String? featureId,
      String featureName,
      String categoryName,
      String? featureOptionValue,
      String? customValue});
}

/// @nodoc
class _$RoomFeatureDtoCopyWithImpl<$Res, $Val extends RoomFeatureDto>
    implements $RoomFeatureDtoCopyWith<$Res> {
  _$RoomFeatureDtoCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of RoomFeatureDto
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? featureId = freezed,
    Object? featureName = null,
    Object? categoryName = null,
    Object? featureOptionValue = freezed,
    Object? customValue = freezed,
  }) {
    return _then(_value.copyWith(
      id: null == id
          ? _value.id
          : id // ignore: cast_nullable_to_non_nullable
              as String,
      featureId: freezed == featureId
          ? _value.featureId
          : featureId // ignore: cast_nullable_to_non_nullable
              as String?,
      featureName: null == featureName
          ? _value.featureName
          : featureName // ignore: cast_nullable_to_non_nullable
              as String,
      categoryName: null == categoryName
          ? _value.categoryName
          : categoryName // ignore: cast_nullable_to_non_nullable
              as String,
      featureOptionValue: freezed == featureOptionValue
          ? _value.featureOptionValue
          : featureOptionValue // ignore: cast_nullable_to_non_nullable
              as String?,
      customValue: freezed == customValue
          ? _value.customValue
          : customValue // ignore: cast_nullable_to_non_nullable
              as String?,
    ) as $Val);
  }
}

/// @nodoc
abstract class _$$RoomFeatureDtoImplCopyWith<$Res>
    implements $RoomFeatureDtoCopyWith<$Res> {
  factory _$$RoomFeatureDtoImplCopyWith(_$RoomFeatureDtoImpl value,
          $Res Function(_$RoomFeatureDtoImpl) then) =
      __$$RoomFeatureDtoImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call(
      {String id,
      String? featureId,
      String featureName,
      String categoryName,
      String? featureOptionValue,
      String? customValue});
}

/// @nodoc
class __$$RoomFeatureDtoImplCopyWithImpl<$Res>
    extends _$RoomFeatureDtoCopyWithImpl<$Res, _$RoomFeatureDtoImpl>
    implements _$$RoomFeatureDtoImplCopyWith<$Res> {
  __$$RoomFeatureDtoImplCopyWithImpl(
      _$RoomFeatureDtoImpl _value, $Res Function(_$RoomFeatureDtoImpl) _then)
      : super(_value, _then);

  /// Create a copy of RoomFeatureDto
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? featureId = freezed,
    Object? featureName = null,
    Object? categoryName = null,
    Object? featureOptionValue = freezed,
    Object? customValue = freezed,
  }) {
    return _then(_$RoomFeatureDtoImpl(
      id: null == id
          ? _value.id
          : id // ignore: cast_nullable_to_non_nullable
              as String,
      featureId: freezed == featureId
          ? _value.featureId
          : featureId // ignore: cast_nullable_to_non_nullable
              as String?,
      featureName: null == featureName
          ? _value.featureName
          : featureName // ignore: cast_nullable_to_non_nullable
              as String,
      categoryName: null == categoryName
          ? _value.categoryName
          : categoryName // ignore: cast_nullable_to_non_nullable
              as String,
      featureOptionValue: freezed == featureOptionValue
          ? _value.featureOptionValue
          : featureOptionValue // ignore: cast_nullable_to_non_nullable
              as String?,
      customValue: freezed == customValue
          ? _value.customValue
          : customValue // ignore: cast_nullable_to_non_nullable
              as String?,
    ));
  }
}

/// @nodoc
@JsonSerializable()
class _$RoomFeatureDtoImpl implements _RoomFeatureDto {
  const _$RoomFeatureDtoImpl(
      {required this.id,
      this.featureId,
      required this.featureName,
      required this.categoryName,
      this.featureOptionValue,
      this.customValue});

  factory _$RoomFeatureDtoImpl.fromJson(Map<String, dynamic> json) =>
      _$$RoomFeatureDtoImplFromJson(json);

  @override
  final String id;
  @override
  final String? featureId;
  @override
  final String featureName;
  @override
  final String categoryName;
  @override
  final String? featureOptionValue;
  @override
  final String? customValue;

  @override
  String toString() {
    return 'RoomFeatureDto(id: $id, featureId: $featureId, featureName: $featureName, categoryName: $categoryName, featureOptionValue: $featureOptionValue, customValue: $customValue)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$RoomFeatureDtoImpl &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.featureId, featureId) ||
                other.featureId == featureId) &&
            (identical(other.featureName, featureName) ||
                other.featureName == featureName) &&
            (identical(other.categoryName, categoryName) ||
                other.categoryName == categoryName) &&
            (identical(other.featureOptionValue, featureOptionValue) ||
                other.featureOptionValue == featureOptionValue) &&
            (identical(other.customValue, customValue) ||
                other.customValue == customValue));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(runtimeType, id, featureId, featureName,
      categoryName, featureOptionValue, customValue);

  /// Create a copy of RoomFeatureDto
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$RoomFeatureDtoImplCopyWith<_$RoomFeatureDtoImpl> get copyWith =>
      __$$RoomFeatureDtoImplCopyWithImpl<_$RoomFeatureDtoImpl>(
          this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$RoomFeatureDtoImplToJson(
      this,
    );
  }
}

abstract class _RoomFeatureDto implements RoomFeatureDto {
  const factory _RoomFeatureDto(
      {required final String id,
      final String? featureId,
      required final String featureName,
      required final String categoryName,
      final String? featureOptionValue,
      final String? customValue}) = _$RoomFeatureDtoImpl;

  factory _RoomFeatureDto.fromJson(Map<String, dynamic> json) =
      _$RoomFeatureDtoImpl.fromJson;

  @override
  String get id;
  @override
  String? get featureId;
  @override
  String get featureName;
  @override
  String get categoryName;
  @override
  String? get featureOptionValue;
  @override
  String? get customValue;

  /// Create a copy of RoomFeatureDto
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$RoomFeatureDtoImplCopyWith<_$RoomFeatureDtoImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
