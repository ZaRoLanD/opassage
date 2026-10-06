import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opassage/features/home/domain/models/home_promotion.dart';
import 'package:opassage/features/home/presentation/widgets/promo_section.dart';

void main() {
  testWidgets('le carrousel vide n invente pas de promotion', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: PromoSection(promotions: []))),
    );

    expect(find.text('Aucune nouveauté disponible'), findsOneWidget);
    expect(find.text('PROMO - 25 %'), findsNothing);
    expect(find.byType(AnimatedContainer), findsNothing);
  });

  testWidgets('une offre sans badge ne recoit pas de badge fictif',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: PromoSection(
            promotions: [HomePromotion(id: '1', title: 'Offre réelle')],
          ),
        ),
      ),
    );

    expect(find.text('Offre réelle'), findsOneWidget);
    expect(find.text('PROMO'), findsNothing);
  });
}
