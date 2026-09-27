import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opassage/features/hote/domain/models/host_models.dart';
import 'package:opassage/features/hote/presentation/pages/hote_reservation_detail_page.dart';

void main() {
  testWidgets('les détails restent sans débordement sur un petit écran', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(
      tester.platformDispatcher.clearTextScaleFactorTestValue,
    );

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

    final availableCenter = tester.getCenter(find.text('Disponible'));
    final unavailableCenter = tester.getCenter(find.text('Indisponible'));
    expect(availableCenter.dy, closeTo(unavailableCenter.dy, 0.1));
    expect(unavailableCenter.dx, greaterThan(availableCenter.dx));

    await tester.drag(
        find.byType(SingleChildScrollView), const Offset(0, -900));
    await tester.pump();
    expect(find.text('Détails de la commande'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('les actions restent accessibles sur un écran très étroit', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(280, 480);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    const reservation = HostReservation(
      id: 'reservation-2',
      reservationNumber: 'RES-2',
      roomName: 'Chambre',
      establishmentName: 'Établissement',
      opasseurName: 'Client',
      status: 'PENDING',
      totalAmount: 10000,
      paidAmount: 0,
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
    final availableCenter = tester.getCenter(find.text('Disponible'));
    final unavailableCenter = tester.getCenter(find.text('Indisponible'));
    expect(availableCenter.dx, closeTo(unavailableCenter.dx, 0.1));
    expect(unavailableCenter.dy, greaterThan(availableCenter.dy));
  });
}
