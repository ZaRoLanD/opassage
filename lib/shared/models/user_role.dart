import 'package:json_annotation/json_annotation.dart';

enum UserRole {
  @JsonValue('HOTE')
  hote,

  @JsonValue('OPASSEUR')
  opasseur,

  @JsonValue('ADMIN')
  admin,

  @JsonValue('SUPPORT')
  support,
}
