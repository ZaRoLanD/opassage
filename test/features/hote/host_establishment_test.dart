import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opassage/features/hote/domain/models/host_models.dart';
import 'package:opassage/features/hote/presentation/pages/hote_add_establishment_page.dart';
import 'package:opassage/features/hote/presentation/providers/hote_providers.dart';

void main() {
  test('lit le nombre de résidences et conserve la donnée historique', () {
    final establishment = HostEstablishment.fromJson({
      'id': 'establishment-1',
      'name': 'Résidence R+2',
      'establishmentType': 'RESIDENCE_MEUBLEE',
      'totalRooms': 4,
      'totalResidences': 3,
      'validationStatus': 'PENDING',
      'isActive': true,
    });

    expect(establishment.totalRooms, 4);
    expect(establishment.totalResidences, 3);
  });

  test('reste compatible avec une ancienne résidence sans nouveau champ', () {
    final establishment = HostEstablishment.fromJson({
      'id': 'establishment-legacy',
      'name': 'Ancienne résidence',
      'establishmentType': 'RESIDENCE_MEUBLEE',
      'totalRooms': 3,
      'validationStatus': 'APPROVED',
      'isActive': true,
    });

    expect(establishment.totalRooms, 3);
    expect(establishment.totalResidences, isNull);
  });

  testWidgets('affiche le nombre de résidences seulement pour une résidence', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          establishmentFeaturesProvider.overrideWith((ref) async => []),
        ],
        child: const MaterialApp(home: HoteAddEstablishmentPage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(
        find.text("Nombre de résidences dans l'établissement"), findsNothing);

    await tester.tap(find.text('Résidence meublée'));
    await tester.pump();
    await tester.drag(find.byType(ListView), const Offset(0, -500));
    await tester.pumpAndSettle();

    expect(
      find.text("Nombre de résidences dans l'établissement"),
      findsOneWidget,
    );
    expect(find.text('Nombre de pièces dans la résidence'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  test('lit le nombre de pièces sur un hébergement de résidence', () {
    final room = HostRoom.fromJson({
      'id': 'room-1',
      'name': 'Appartement 4 pièces',
      'establishmentName': 'Résidence R+2',
      'establishmentType': 'RESIDENCE_MEUBLEE',
      'capacity': 6,
      'numberOfPieces': 4,
      'isAvailable': true,
    });

    expect(room.numberOfPieces, 4);
  });
}
