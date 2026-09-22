import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opassage/core/api/dio_provider.dart';
import 'package:opassage/features/profile/presentation/pages/premium_page.dart';

void main() {
  testWidgets('l’historique Premium montre les abonnements terminés',
      (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final now = DateTime.now();
    final past = List.generate(4, (index) {
      final end = now.subtract(Duration(days: index + 1));
      return {
        'status': 'ACTIVE',
        'currentlyActive': false,
        'planName': 'Ancien ${index + 1}',
        'pricePaid': 25000,
        'durationDays': 30,
        'provider': 'WAVE',
        'startsAt': end.subtract(const Duration(days: 30)).toIso8601String(),
        'endsAt': end.toIso8601String(),
      };
    });
    final subscriptions = [
      ...past,
      {
        'status': 'ACTIVE',
        'currentlyActive': true,
        'planName': 'En cours',
        'endsAt': now.add(const Duration(days: 10)).toIso8601String(),
      },
      {
        'status': 'ACTIVE',
        'currentlyActive': false,
        'planName': 'À venir',
        'endsAt': now.add(const Duration(days: 40)).toIso8601String(),
      },
      {'status': 'FAILED', 'planName': 'Paiement échoué'},
    ];
    final dio = Dio()
      ..interceptors.add(InterceptorsWrapper(
        onRequest: (options, handler) => handler.resolve(Response(
          requestOptions: options,
          data: {
            'data': options.path == '/premium/my'
                ? subscriptions
                : <Map<String, dynamic>>[],
          },
        )),
      ));

    await tester.pumpWidget(ProviderScope(
      overrides: [dioProvider.overrideWithValue(dio)],
      child: const MaterialApp(home: PremiumPage()),
    ));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(find.text('Historique des abonnements'), 150);
    expect(find.text('Historique des abonnements'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Voir tout l’historique (4)'),
      150,
    );
    await tester.tap(find.text('Voir tout l’historique (4)'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Ancien 4'), 150);

    expect(find.text('Ancien 4'), findsOneWidget);
    expect(find.text('À venir'), findsNothing);
    expect(find.text('Paiement échoué'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
