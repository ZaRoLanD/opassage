import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opassage/features/hote/domain/models/host_models.dart';
import 'package:opassage/features/hote/presentation/pages/hote_reservation_detail_page.dart';

void main() {
  testWidgets('les détails restent sans débordement sur un petit écran', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    const reservation = HostReservation(
      id: 'reservation-1',
      reservationNumber: 'RESERVATION-2026-TRES-LONGUE-0001',
      roomName: 'Suite présidentielle avec un nom particulièrement long',
      establishmentName:
          'Résidence Hôtel Internationale au Nom Exceptionnellement Long',
      establishmentType: 'HOTEL',
      city: 'Abidjan',
      neighborhood: 'Cocody Deux-Plateaux Vallons',
      opasseurName: 'Client avec un nom particulièrement long',
      status: 'PENDING',
      totalAmount: 123456789,
      unitPrice: 123456789,
      paidAmount: 0,
      depositAmount: 98765432,
    );

    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: HoteReservationDetailPage(reservation: reservation),
        ),
      ),
    );
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.textContaining('Résidence Hôtel'), findsOneWidget);
    expect(find.byType(SingleChildScrollView), findsOneWidget);
    expect(find.text('Disponible'), findsOneWidget);
    expect(find.text('Indisponible'), findsOneWidget);
  });
}
