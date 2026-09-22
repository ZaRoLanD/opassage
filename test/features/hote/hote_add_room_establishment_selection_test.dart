import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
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
        find.text('Nombre de pièces (facultatif)'),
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
        find.text('Nombre de pièces (facultatif)'),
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

  testWidgets(
    'le bouton et le geste retour reviennent sans casser la page précédente',
    (tester) async {
      const establishment = HostEstablishment(
        id: 'establishment-1',
        name: 'Hôtel des Lagunes',
        establishmentType: 'HOTEL',
        validationStatus: 'VALIDATED',
        isActive: true,
      );
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (context, state) => Scaffold(
              body: Center(
                child: FilledButton(
                  onPressed: () => context.push('/ajouter'),
                  child: const Text('Ouvrir le formulaire'),
                ),
              ),
            ),
          ),
          GoRoute(
            path: '/ajouter',
            builder: (context, state) => const HoteAddRoomPage(
              establishment: establishment,
              returnAfterCreation: true,
            ),
          ),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            hoteEstablishmentsProvider.overrideWith(
              (ref) async => const [establishment],
            ),
            roomFeaturesProvider.overrideWith(
              (ref) async => const <RoomFeatureOption>[],
            ),
          ],
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Ouvrir le formulaire'));
      await tester.pumpAndSettle();
      expect(find.text("Finalisation de l'enregistrement"), findsOneWidget);

      await tester.tap(find.byIcon(Icons.chevron_left));
      await tester.pumpAndSettle();
      expect(find.text('Ouvrir le formulaire'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Ouvrir le formulaire'));
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Ouvrir le formulaire'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
