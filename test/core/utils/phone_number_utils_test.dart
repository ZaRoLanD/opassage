import 'package:flutter_test/flutter_test.dart';
import 'package:opassage/core/utils/phone_number_utils.dart';

void main() {
  group('PhoneNumberUtils', () {
    test('conserve le zéro initial du numéro ivoirien', () {
      final phone = PhoneNumberUtils.normalize(
        countryCode: '+225',
        nationalNumber: '05 46 80 47 23',
      );

      expect(phone, '+2250546804723');
      expect(PhoneNumberUtils.isValidIvorianMobile(phone), isTrue);
    });

    test('accepte un numéro ivoirien collé avec son indicatif', () {
      final phone = PhoneNumberUtils.normalize(
        countryCode: '+225',
        nationalNumber: '+225 07 07 07 07 07',
      );

      expect(phone, '+2250707070707');
      expect(PhoneNumberUtils.isValidIvorianMobile(phone), isTrue);
    });

    test('refuse un ancien numéro ivoirien à huit chiffres', () {
      final phone = PhoneNumberUtils.normalize(
        countryCode: '+225',
        nationalNumber: '07 07 07 07',
      );

      expect(PhoneNumberUtils.isValidIvorianMobile(phone), isFalse);
    });

    test('normalise aussi les numéros internationaux non ivoiriens', () {
      final phone = PhoneNumberUtils.normalize(
        countryCode: '+229',
        nationalNumber: '97 00 00 00',
      );

      expect(phone, '+22997000000');
      expect(PhoneNumberUtils.isValidInternational(phone), isTrue);
    });
  });
}
