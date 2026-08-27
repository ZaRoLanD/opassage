import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opassage/core/storage/secure_storage_service.dart';
import 'package:opassage/features/auth/data/service/pending_otp_service.dart';
import 'package:opassage/features/auth/domain/models/registration_draft.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late SecureStorageService storage;
  late PendingOtpService service;

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    storage = SecureStorageService();
    service = PendingOtpService(storage);
  });

  test('restores an OTP challenge with its timing information', () async {
    final draft = RegistrationDraft(
      channel: 'EMAIL',
      destination: 'client@example.com',
      challengeId: 'challenge-id',
      expiresAt: DateTime.now().toUtc().add(const Duration(minutes: 10)),
    );

    final remembered = await service.rememberChallenge(draft);
    final restored = await service.restore();

    expect(restored?.challengeId, 'challenge-id');
    expect(restored?.destination, 'client@example.com');
    expect(restored?.expiresAt, remembered.expiresAt);
    expect(restored?.resendAvailableAt, isNotNull);
  });

  test('keeps an expired challenge so the user can request a new OTP',
      () async {
    final expired = RegistrationDraft(
      channel: 'SMS',
      destination: '+2250707070707',
      challengeId: 'expired-challenge',
      expiresAt: DateTime.now().toUtc().subtract(const Duration(minutes: 1)),
    );

    await service.rememberChallenge(expired);
    final restored = await service.restore();

    expect(restored?.isExpired, isTrue);
  });

  test('clears a verified flow whose verification token has expired', () async {
    final expired = RegistrationDraft(
      channel: 'EMAIL',
      destination: 'client@example.com',
      challengeId: 'verified-challenge',
      verificationToken: 'verification-token',
      expiresAt: DateTime.now().toUtc().subtract(const Duration(seconds: 1)),
    );

    await service.rememberVerified(expired);

    expect(await service.restore(), isNull);
    expect(await storage.getPendingOtpFlow(), isNull);
  });
}
