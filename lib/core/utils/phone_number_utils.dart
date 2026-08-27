abstract final class PhoneNumberUtils {
  static String digitsOnly(String value) =>
      value.replaceAll(RegExp(r'\D'), '');

  static String normalize({
    required String countryCode,
    required String nationalNumber,
  }) {
    final dialCode = digitsOnly(countryCode);
    var nationalDigits = digitsOnly(nationalNumber);

    if (dialCode.isEmpty || nationalDigits.isEmpty) return '';

    // Le champ peut parfois restituer le numéro complet. On retire alors
    // l'indicatif une seule fois avant de reconstruire une valeur E.164.
    if (nationalDigits.startsWith(dialCode) &&
        nationalDigits.length > dialCode.length + 7) {
      nationalDigits = nationalDigits.substring(dialCode.length);
    }

    return '+$dialCode$nationalDigits';
  }

  static bool isValidInternational(String value) =>
      RegExp(r'^\+[1-9]\d{7,14}$').hasMatch(value);

  static bool isValidIvorianMobile(String value) =>
      RegExp(r'^\+225(?:01|05|07)\d{8}$').hasMatch(value);
}
