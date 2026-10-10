import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:opassage/features/booking/presentation/pages/booking_page.dart';
import 'package:opassage/features/room/domain/models/room_detail.dart';

void main() {
  setUpAll(() => initializeDateFormatting('fr_FR'));

  const room = RoomDetail(
    id: 'room-id',
    establishmentId: 'establishment-id',
    name: 'Chambre test',
    pricings: [
      RoomPricing(id: 'dayuse', pricingType: 'REPOS', durationValue: 2),
      RoomPricing(id: 'night', pricingType: 'SHORT_STAY'),
    ],
  );

  Future<void> pumpBooking(
      WidgetTester tester, List<String> pricingTypes) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: BookingPage(room: room, pricingTypes: pricingTypes),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('une recherche Dayuse ne propose que le tarif Repos',
      (tester) async {
    await pumpBooking(tester, const ['REPOS']);

    expect(find.text('Repos'), findsWidgets);
    expect(find.text('Court séjour'), findsNothing);
  });

  testWidgets('une recherche court séjour exclut le tarif Dayuse',
      (tester) async {
    await pumpBooking(tester, const ['SHORT_STAY']);

    expect(find.text('Court séjour'), findsOneWidget);
    expect(find.text('Repos'), findsNothing);
  });

  testWidgets('une ouverture directe conserve les différents tarifs',
      (tester) async {
    await pumpBooking(tester, const []);

    expect(find.text('Repos'), findsWidgets);
    expect(find.text('Court séjour'), findsOneWidget);
  });
}
