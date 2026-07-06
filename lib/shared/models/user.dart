import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:opassage/shared/models/user_role.dart';

part 'user.freezed.dart';
part 'user.g.dart';

@freezed
class User with _$User {
  const factory User({
    required String id,
    required String email,
    required List<UserRole> roles,
    String? firstName,
    String? lastName,
    String? phoneNumber,
    String? profilePhotoUrl,
    @Default(false) bool isVerified,
    @Default(false) bool emailVerified,
    @Default(false) bool phoneVerified,
  }) = _User;

  factory User.fromJson(Map<String, dynamic> json) => _$UserFromJson(json);
}
