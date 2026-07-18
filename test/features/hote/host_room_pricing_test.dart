import 'package:flutter_test/flutter_test.dart';
import 'package:opassage/features/hote/domain/models/host_models.dart';

void main() {
  group('HostRoom displayPricings', () {
    test('affiche la premiere heure pour une chambre repos', () {
      final room = _room([
        _pricing(type: 'REPOS', duration: 2, price: 900),
        _pricing(type: 'REPOS', duration: 1, price: 500),
      ]);

      expect(room.displayPricings, hasLength(1));
      expect(room.displayPricings.single.durationValue, 1);
      expect(room.displayPricings.single.weekdayPrice, 500);
      expect(room.displayPricings.single.unitLabel, '/ heure');
    });

    test('affiche les deux creneaux demi-journee dans leur ordre', () {
      final room = _room([
        _pricing(
          type: 'HALF_DAY',
          price: 600,
          startTime: '14:00:00',
          endTime: '20:00:00',
        ),
        _pricing(
          type: 'HALF_DAY',
          price: 500,
          startTime: '08:00:00',
          endTime: '14:00:00',
        ),
      ]);

      expect(room.displayPricings, hasLength(2));
      expect(room.displayPricings.first.unitLabel, '/ 08h-14h');
      expect(room.displayPricings.last.unitLabel, '/ 14h-20h');
    });

    test('affiche le premier palier de deux nuits pour un long sejour', () {
      final room = _room([
        _pricing(type: 'LONG_STAY', duration: 3, price: 700),
        _pricing(type: 'LONG_STAY', duration: 2, price: 500),
      ]);

      expect(room.displayPricings, hasLength(1));
      expect(room.displayPricings.single.durationValue, 2);
      expect(room.displayPricings.single.unitLabel, '/ 2 nuits');
    });
  });
}

HostRoom _room(List<HostRoomPricing> pricings) => HostRoom(
      id: 'room-1',
      name: 'Chambre test',
      establishmentName: 'Residence test',
      capacity: 2,
      isAvailable: true,
      features: const [],
      pricings: pricings,
    );

HostRoomPricing _pricing({
  required String type,
  int duration = 1,
  required double price,
  String? startTime,
  String? endTime,
}) =>
    HostRoomPricing(
      pricingType: type,
      durationValue: duration,
      startTime: startTime,
      endTime: endTime,
      weekdayPrice: price,
      weekendPrice: price,
    );
