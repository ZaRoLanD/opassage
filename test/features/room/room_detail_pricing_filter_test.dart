import 'package:flutter_test/flutter_test.dart';
import 'package:opassage/features/room/domain/models/room_detail.dart';

void main() {
  const room = RoomDetail(
    id: 'room-id',
    establishmentId: 'establishment-id',
    name: 'Suite test',
    pricings: [
      RoomPricing(
        id: 'long',
        pricingType: 'LONG_STAY',
        durationValue: 7,
      ),
      RoomPricing(
        id: 'repos',
        pricingType: 'REPOS',
        durationValue: 3,
      ),
      RoomPricing(
        id: 'short',
        pricingType: 'SHORT_STAY',
      ),
      RoomPricing(
        id: 'half-day',
        pricingType: 'HALF_DAY',
      ),
    ],
  );

  test('conserve uniquement les tarifs du filtre sélectionné', () {
    final filtered = room.pricingsForTypes(['SHORT_STAY', 'LONG_STAY']);

    expect(
      filtered.map((pricing) => pricing.pricingType),
      ['LONG_STAY', 'SHORT_STAY'],
    );
  });

  test('une ouverture sans filtre conserve toutes les tarifications', () {
    expect(room.pricingsForTypes(const []), room.sortedPricings);
  });
}
