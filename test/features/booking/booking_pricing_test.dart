import 'package:flutter_test/flutter_test.dart';
import 'package:opassage/features/booking/domain/models/booking_pricing.dart';

void main() {
  test('le tarif weekend couvre vendredi, samedi et dimanche', () {
    expect(isWeekendBookingDate(DateTime(2026, 9, 24)), isFalse); // jeudi
    expect(isWeekendBookingDate(DateTime(2026, 9, 25)), isTrue); // vendredi
    expect(isWeekendBookingDate(DateTime(2026, 9, 26)), isTrue); // samedi
    expect(isWeekendBookingDate(DateTime(2026, 9, 27)), isTrue); // dimanche
    expect(isWeekendBookingDate(DateTime(2026, 9, 28)), isFalse); // lundi
  });
}
