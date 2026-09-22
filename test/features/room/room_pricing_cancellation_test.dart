import 'package:flutter_test/flutter_test.dart';
import 'package:opassage/features/room/data/dto/room_detail_dto.dart';
import 'package:opassage/features/room/domain/models/room_detail.dart';

void main() {
  group('RoomPricing cancellation policy', () {
    test('reads the pricing-specific delay from the API', () {
      final dto = RoomPricingDto.fromJson({
        'id': 'pricing-1',
        'pricingType': 'LONG_STAY',
        'cancellationBeforeMinutes': 2880,
      });

      expect(dto.cancellationBeforeMinutes, 2880);
    });

    test('keeps a compatible default for an older API response', () {
      final dto = RoomPricingDto.fromJson({
        'id': 'pricing-1',
        'pricingType': 'REPOS',
      });

      expect(dto.cancellationBeforeMinutes, 15);
    });

    test('formats hours and days for the opasseur', () {
      const hourly = RoomPricing(
        id: 'pricing-1',
        pricingType: 'REPOS',
        cancellationBeforeMinutes: 120,
      );
      const daily = RoomPricing(
        id: 'pricing-2',
        pricingType: 'LONG_STAY',
        cancellationBeforeMinutes: 2880,
      );

      expect(hourly.cancellationLabel, '2 heures avant');
      expect(daily.cancellationLabel, '2 jours avant');
    });
  });
}
