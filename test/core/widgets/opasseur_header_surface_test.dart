import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opassage/core/widgets/opasseur_header_surface.dart';
import 'package:opassage/features/profile/premium_subscriptions_provider.dart';

void main() {
  for (final premium in [false, true]) {
    testWidgets('entete opasseur ${premium ? 'premium' : 'classic'} neutre',
        (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            isOpasseurPremiumProvider.overrideWith((ref) => premium),
          ],
          child: const MaterialApp(
            home: Scaffold(
              body: OpasseurHeaderSurface(child: Text('Commandes')),
            ),
          ),
        ),
      );

      expect(
        find.descendant(
          of: find.byType(OpasseurHeaderSurface),
          matching: find.byType(Container),
        ),
        findsNothing,
      );
      expect(find.text('Commandes'), findsOneWidget);
    });
  }
}
