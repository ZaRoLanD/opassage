import 'package:flutter_test/flutter_test.dart';
import 'package:opassage/features/auth/domain/models/verification_status.dart';

void main() {
  group('VerificationStatus', () {
    test('parse les indicateurs de verification depuis le JSON', () {
      final status = VerificationStatus.fromJson({
        'emailVerified': true,
        'phoneVerified': false,
        'isVerified': false,
      });

      expect(status.emailVerified, isTrue);
      expect(status.phoneVerified, isFalse);
      expect(status.isVerified, isFalse);
    });

    test('utilise false quand une valeur est absente', () {
      final status = VerificationStatus.fromJson(const <String, dynamic>{});

      expect(status.emailVerified, isFalse);
      expect(status.phoneVerified, isFalse);
      expect(status.isVerified, isFalse);
    });
  });
}
