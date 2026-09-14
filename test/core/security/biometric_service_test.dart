import 'package:flutter_test/flutter_test.dart';
import 'package:opassage/core/auth/session_manager.dart';
import 'package:opassage/core/security/biometric_service.dart';
import 'package:opassage/core/storage/secure_storage_service.dart';
import 'package:opassage/shared/models/user.dart';
import 'package:opassage/shared/models/user_role.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('conserve un réglage de verrouillage distinct pour chaque compte',
      () async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();
    final sessionManager = SessionManager(SecureStorageService());
    final service = BiometricService(
      sessionManager,
      preferencesLoader: () async => preferences,
    );

    sessionManager.setCurrentUser(_user('host-1'));
    await service.enable();

    sessionManager.setCurrentUser(_user('host-2'));
    await service.disable();

    expect(preferences.getBool('biometric_enabled_host-1'), isTrue);
    expect(preferences.getBool('biometric_enabled_host-2'), isFalse);
    expect(preferences.getBool('biometric_setup_completed_host-1'), isTrue);
    expect(preferences.getBool('biometric_setup_completed_host-2'), isTrue);
    expect(preferences.containsKey(r'biometric_enabled_$id'), isFalse);
  });
}

User _user(String id) => User(
      id: id,
      email: '$id@example.com',
      roles: const [UserRole.hote],
      isVerified: true,
    );
