import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:opassage/features/search/presentation/providers/search_notifier.dart';
import 'package:opassage/features/search/presentation/widgets/search_map_empty_state.dart';

void main() {
  group('SearchState.shouldShowEmptyMapResults', () {
    test('reste masqué avant la première recherche', () {
      expect(const SearchState().shouldShowEmptyMapResults, isFalse);
    });

    test('s’affiche après une recherche terminée sans résultat', () {
      const state = SearchState(mapCenter: LatLng(5.35, -4.01));

      expect(state.shouldShowEmptyMapResults, isTrue);
    });

    test('reste masqué pendant le chargement et en cas d’erreur', () {
      const loading = SearchState(
        mapCenter: LatLng(5.35, -4.01),
        isLoadingRooms: true,
      );
      const failed = SearchState(
        mapCenter: LatLng(5.35, -4.01),
        error: 'Erreur réseau',
      );

      expect(loading.shouldShowEmptyMapResults, isFalse);
      expect(failed.shouldShowEmptyMapResults, isFalse);
    });
  });

  testWidgets('le message vide reste lisible sur un petit écran', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 480);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    var modifyTapped = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(20),
            child: SearchMapEmptyState(
              onModifySearch: () => modifyTapped = true,
            ),
          ),
        ),
      ),
    );

    expect(find.text('Aucun établissement trouvé'), findsOneWidget);
    expect(find.text('Modifier la recherche'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Modifier la recherche'));
    expect(modifyTapped, isTrue);
  });
}
