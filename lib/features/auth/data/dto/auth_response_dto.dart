import 'package:freezed_annotation/freezed_annotation.dart';

part 'auth_response_dto.freezed.dart';
part 'auth_response_dto.g.dart';

@freezed
class AuthResponseDto with _$AuthResponseDto {
  const factory AuthResponseDto({
    required String userId,
    required String firstName,
    required String lastName,
    required String email,
    required String phoneNumber,
    String? profilePhotoUrl,
    @Default(false) bool isVerified,
    @Default(false) bool emailVerified,
    @Default(false) bool phoneVerified,
    @Default([]) List<String> roles,
    String? accessToken,
    String? refreshToken,
  }) = _AuthResponseDto;

  factory AuthResponseDto.fromJson(Map<String, dynamic> json) =>
      _$AuthResponseDtoFromJson(json);
}
