import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opassage/features/home/presentation/widgets/home_bottom_nav_bar.dart';
import 'package:opassage/features/home/presentation/widgets/search_section.dart';
import 'package:opassage/features/hote/presentation/widgets/hote_bottom_nav_bar.dart';

void main() {
  Future<void> setSmallScreen(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
  }

  testWidgets('les choix Hotel et Residence restent dans la carte',
      (tester) async {
    await setSmallScreen(tester);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: SearchSection(onTypeSelected: (_) {}),
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.text('Hôtel'), findsOneWidget);
    expect(find.text('Résidence'), findsOneWidget);
  });

  testWidgets('les choix restent alignes sur un ecran standard',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(412, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: SearchSection(onTypeSelected: (_) {}),
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
  });

  testWidgets('les libelles restent visibles a 360 px', (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          bottomNavigationBar: HomeBottomNavBar(
            currentIndex: 0,
            onTap: (_) {},
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.text('Accueil'), findsOneWidget);
  });

  testWidgets('la navigation opasseur ne deborde pas', (tester) async {
    await setSmallScreen(tester);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          bottomNavigationBar: HomeBottomNavBar(
            currentIndex: 0,
            onTap: (_) {},
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.text('Accueil'), findsNothing);
    expect(find.byIcon(Icons.home_outlined), findsOneWidget);
  });

  testWidgets('la navigation hote ne deborde pas', (tester) async {
    await setSmallScreen(tester);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          bottomNavigationBar: HoteBottomNavBar(
            currentIndex: 0,
            onTap: (_) {},
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.text('Accueil'), findsNothing);
    expect(find.byIcon(Icons.home_outlined), findsOneWidget);
  });
}
