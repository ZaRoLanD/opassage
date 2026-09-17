import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opassage/core/api/dio_provider.dart';
import 'package:opassage/features/profile/presentation/pages/premium_page.dart';

void main() {
  testWidgets('Premium reste utilisable sur un écran de 320 px',
      (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final dio = Dio()
      ..interceptors.add(InterceptorsWrapper(
        onRequest: (options, handler) => handler.resolve(Response(
          requestOptions: options,
          data: {
            'data': options.path == '/premium/plans'
                ? [
                    {
                      'id': 'plan-1',
                      'name': 'Formule Premium avec un nom assez long',
                      'durationDays': 30,
                      'price': 25000,
                    }
                  ]
                : <Object>[],
          },
        )),
      ));

    await tester.pumpWidget(ProviderScope(
      overrides: [dioProvider.overrideWithValue(dio)],
      child: MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: const TextScaler.linear(1.3),
          ),
          child: child!,
        ),
        home: const PremiumPage(),
      ),
    ));
    await tester.pumpAndSettle();

    final wave = find.widgetWithText(FilledButton, 'Payer avec Wave');
    final djamo = find.widgetWithText(OutlinedButton, 'Payer avec Djamo');
    expect(wave, findsOneWidget);
    expect(djamo, findsOneWidget);
    expect(tester.getTopLeft(djamo).dy,
        greaterThan(tester.getBottomLeft(wave).dy));
    expect(tester.getTopRight(wave).dx, lessThanOrEqualTo(320));
    expect(tester.getTopRight(djamo).dx, lessThanOrEqualTo(320));
    expect(tester.takeException(), isNull);
  });
}
