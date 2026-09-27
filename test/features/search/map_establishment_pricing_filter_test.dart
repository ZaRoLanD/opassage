import 'package:flutter_test/flutter_test.dart';
import 'package:opassage/features/home/domain/models/home_room.dart';
import 'package:opassage/features/search/domain/models/map_establishment.dart';
import 'package:opassage/features/search/domain/models/pricing_filter.dart';

void main() {
  const establishment = MapEstablishment(
    id: 'establishment-1',
    name: 'Hôtel test',
    type: 'HOTEL',
    city: 'Abidjan',
    neighborhood: 'Cocody',
    rooms: [
      HomeRoom(
        roomId: 'mixed',
        roomName: 'Suite polyvalente',
        establishmentId: 'establishment-1',
        establishmentName: 'Hôtel test',
        establishmentType: 'HOTEL',
        city: 'Abidjan',
        neighborhood: 'Cocody',
        pricingType: 'SHORT_STAY',
        weekdayPrice: 25000,
        pricings: [
          HomeRoomPricing(
            pricingType: 'SHORT_STAY',
            durationValue: 1,
            weekdayPrice: 25000,
            weekendPrice: 30000,
          ),
          HomeRoomPricing(
            pricingType: 'REPOS',
            durationValue: 3,
            weekdayPrice: 5000,
            weekendPrice: 6000,
          ),
        ],
      ),
      HomeRoom(
        roomId: 'night-only',
        roomName: 'Chambre nuit',
        establishmentId: 'establishment-1',
        establishmentName: 'Hôtel test',
        establishmentType: 'HOTEL',
        city: 'Abidjan',
        neighborhood: 'Cocody',
        pricingType: 'SHORT_STAY',
        weekdayPrice: 18000,
      ),
    ],
  );

  test('Dayuse ne montre que les chambres compatibles et leur prix Dayuse', () {
    final rooms = establishment.roomsForFilter(PricingFilter.repos);

    expect(rooms.map((room) => room.roomId), ['mixed']);
    expect(rooms.single.pricingType, 'REPOS');
    expect(rooms.single.weekdayPrice, 5000);
  });

  test('séjour court ou long conserve les chambres de nuit', () {
    final rooms = establishment.roomsForFilter(PricingFilter.courtLong);

    expect(rooms.map((room) => room.roomId), ['mixed', 'night-only']);
    expect(rooms.first.pricingType, 'SHORT_STAY');
    expect(rooms.first.weekdayPrice, 25000);
  });

  test('sans catégorie choisie, toutes les chambres restent visibles', () {
    expect(establishment.roomsForFilter(null), establishment.rooms);
  });
}
