import 'package:opassage/shared/models/user_role.dart';

abstract class RoleMapper {
  static UserRole? fromString(String role) {
    switch (role) {
      case 'HOTE':
        return UserRole.hote;
      case 'OPASSEUR':
        return UserRole.opasseur;
      case 'ADMIN':
        return UserRole.admin;
      case 'SUPPORT':
        return UserRole.support;
      default:
        return null;
    }
  }

  static List<UserRole> fromList(List<String> roles) {
    return roles.map(fromString).whereType<UserRole>().toList();
  }
}
