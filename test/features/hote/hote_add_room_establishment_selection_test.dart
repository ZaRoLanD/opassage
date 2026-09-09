import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opassage/features/hote/domain/models/host_models.dart';
import 'package:opassage/features/hote/presentation/pages/hote_add_room_page.dart';
import 'package:opassage/features/hote/presentation/providers/hote_providers.dart';

void main() {
  testWidgets(
    'demande de choisir un établissement avant les informations de chambre',
    (tester) async {
      const establishments = [
        HostEstablishment(
          id: 'establishment-1',
          name: 'Hôtel des Lagunes',
          validationStatus: 'VALIDATED',
          isActive: true,
        ),
        HostEstablishment(
          id: 'establishment-2',
          name: 'Résidence des Palmiers',
          validationStatus: 'VALIDATED',
          isActive: true,
        ),
      ];

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            hoteEstablishmentsProvider.overrideWith(
              (ref) async => establishments,
            ),
            roomFeaturesProvider.overrideWith(
              (ref) async => const <RoomFeatureOption>[],
            ),
          ],
          child: const MaterialApp(
            home: HoteAddRoomPage(establishment: null),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Établissement'), findsOneWidget);
      expect(find.text('Sélectionner un établissement'), findsOneWidget);
      expect(find.text('Informations de la chambre'), findsOneWidget);
      expect(find.text('Catégorie de commande'), findsOneWidget);
      expect(find.text('Mode de commande'), findsNothing);

      final establishmentSelect = find.ancestor(
        of: find.text('Sélectionner un établissement'),
        matching: find.byType(DropdownButtonFormField<String>),
      );
      await tester.tap(establishmentSelect);
      await tester.pumpAndSettle();

      expect(find.text('Hôtel des Lagunes'), findsOneWidget);
      expect(find.text('Résidence des Palmiers'), findsOneWidget);

      await tester.tap(find.text('Résidence des Palmiers'));
      await tester.pumpAndSettle();

      expect(find.text('Résidence des Palmiers'), findsWidgets);
      expect(tester.takeException(), isNull);
    },
  );
}
