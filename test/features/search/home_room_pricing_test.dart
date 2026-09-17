import 'package:flutter_test/flutter_test.dart';
import 'package:opassage/features/home/data/dto/room_search_item_dto.dart';
import 'package:opassage/features/home/domain/models/home_room.dart';

void main() {
  test('sélectionne le tarif correspondant au filtre demandé', () {
    const room = HomeRoom(
      roomId: 'room-1',
      roomName: 'Suite polyvalente',
      establishmentId: 'establishment-1',
      establishmentName: 'Hôtel test',
      establishmentType: 'HOTEL',
      city: 'Abidjan',
      neighborhood: 'Cocody',
      pricingType: 'SHORT_STAY',
      durationValue: 1,
      weekdayPrice: 25000,
      weekendPrice: 30000,
      pricings: [
        HomeRoomPricing(
          pricingType: 'SHORT_STAY',
          durationValue: 1,
          weekdayPrice: 25000,
          weekendPrice: 30000,
        ),
        HomeRoomPricing(
          pricingType: 'REPOS',
          durationValue: 1,
          weekdayPrice: 5000,
          weekendPrice: 6000,
        ),
      ],
    );

    final dayUse = room.pricingForTypes(const ['REPOS']);
    expect(dayUse, isNotNull);

    final filteredRoom = room.withPricing(dayUse!);
    expect(filteredRoom.pricingType, 'REPOS');
    expect(filteredRoom.weekdayPrice, 5000);
    expect(filteredRoom.pricings, hasLength(2));
  });

  test('ne correspond pas à une catégorie absente', () {
    const room = HomeRoom(
      roomId: 'room-1',
      roomName: 'Suite',
      establishmentId: 'establishment-1',
      establishmentName: 'Hôtel test',
      establishmentType: 'HOTEL',
      city: 'Abidjan',
      neighborhood: 'Cocody',
      pricingType: 'REPOS',
      weekdayPrice: 5000,
    );

    expect(room.pricingForTypes(const ['LONG_STAY']), isNull);
  });

  test('désérialise toutes les catégories renvoyées par la recherche', () {
    final dto = RoomSearchItemDto.fromJson({
      'roomId': 'room-1',
      'roomName': 'Suite',
      'establishmentId': 'establishment-1',
      'establishmentName': 'Hôtel test',
      'establishmentType': 'HOTEL',
      'numberOfPieces': 4,
      'city': 'Abidjan',
      'neighborhood': 'Cocody',
      'pricings': [
        {
          'pricingType': 'REPOS',
          'durationValue': 1,
          'weekdayPrice': 5000,
          'weekendPrice': 6000,
        },
        {
          'pricingType': 'SHORT_STAY',
          'durationValue': 1,
          'weekdayPrice': 25000,
          'weekendPrice': 30000,
        },
      ],
    });

    expect(dto.pricings, hasLength(2));
    expect(dto.pricings.map((pricing) => pricing.pricingType),
        ['REPOS', 'SHORT_STAY']);
    expect(dto.numberOfPieces, 4);
  });

  test('tolère les données historiques partielles sans perdre le marqueur', () {
    final dto = RoomSearchItemDto.fromJson({
      'roomId': 'room-legacy',
      'roomName': null,
      'establishmentId': 'establishment-1',
      'establishmentName': 'Résidence test',
      'establishmentType': 'RESIDENCE_MEUBLEE',
      'city': 'Cocody',
      'neighborhood': null,
      'latitude': '5.3524425',
      'longitude': '-3.9220839',
      'capacity': '2',
      'isExpress': 'false',
      'pricings': [
        {
          'pricingType': 'LONG_STAY',
          'durationValue': '2',
          'weekdayPrice': '2000',
          'weekendPrice': null,
        },
        {
          'pricingType': null,
          'weekdayPrice': null,
          'weekendPrice': null,
        },
      ],
    });

    expect(dto.roomName, 'Chambre');
    expect(dto.neighborhood, '');
    expect(dto.establishmentLatitude, 5.3524425);
    expect(dto.establishmentLongitude, -3.9220839);
    expect(dto.pricings, hasLength(1));
    expect(dto.pricings.single.weekendPrice, 2000);
  });
}
