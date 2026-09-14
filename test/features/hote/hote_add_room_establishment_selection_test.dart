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
          establishmentType: 'HOTEL',
          validationStatus: 'VALIDATED',
          isActive: true,
        ),
        HostEstablishment(
          id: 'establishment-2',
          name: 'Résidence des Palmiers',
          establishmentType: 'RESIDENCE_MEUBLEE',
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
      expect(find.text('Catégories de commande'), findsOneWidget);
      expect(find.text('Mode de commande'), findsNothing);
      expect(
        find.text('Nombre de pièces dans cet hébergement'),
        findsNothing,
      );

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
      expect(
        find.text('Nombre de pièces dans cet hébergement'),
        findsOneWidget,
      );

      expect(find.text('Repos/Dayuse'), findsOneWidget);
      expect(find.text('Court séjour'), findsOneWidget);
      expect(find.text('Tarifs Repos/Dayuse'), findsOneWidget);
      expect(find.text('Tarifs Court séjour'), findsNothing);

      final shortStayOption =
          find.byKey(const ValueKey('pricing-type-SHORT_STAY'));
      await tester.ensureVisible(shortStayOption);
      await tester.tap(shortStayOption);
      await tester.pumpAndSettle();

      expect(find.text('Tarifs Repos/Dayuse'), findsOneWidget);
      expect(find.text('Tarifs Court séjour'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
