import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opassage/core/utils/toast_service.dart';

void main() {
  tearDown(ToastService.dismiss);

  testWidgets('retire automatiquement le toast après sa durée', (tester) async {
    late BuildContext pageContext;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            pageContext = context;
            return const Scaffold(body: SizedBox());
          },
        ),
      ),
    );

    ToastService.success(pageContext, 'Commande supprimée');
    await tester.pump();
    expect(find.text('Commande supprimée'), findsOneWidget);

    await tester.pump(const Duration(seconds: 3));
    await tester.pump();
    expect(find.text('Commande supprimée'), findsNothing);
  });

  testWidgets('remplace le toast déjà affiché', (tester) async {
    late BuildContext pageContext;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            pageContext = context;
            return const Scaffold(body: SizedBox());
          },
        ),
      ),
    );

    ToastService.info(pageContext, 'Premier message');
    await tester.pump();
    ToastService.error(pageContext, 'Second message');
    await tester.pump();

    expect(find.text('Premier message'), findsNothing);
    expect(find.text('Second message'), findsOneWidget);

    await tester.pump(const Duration(seconds: 3));
    await tester.pump();
    expect(find.text('Second message'), findsNothing);
  });
}
