import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opassage/core/theme/app_theme.dart';
import 'package:opassage/features/home/presentation/widgets/home_header.dart';
import 'package:opassage/features/notifications/presentation/providers/notification_providers.dart';
import 'package:opassage/features/profile/premium_subscriptions_provider.dart';

void main() {
  testWidgets('aucun flash Classic pendant la verification Premium',
      (tester) async {
    final subscriptionRequest = Completer<List<Map<String, dynamic>>>();
    await tester.pumpWidget(ProviderScope(
      overrides: [
        unreadNotificationCountProvider.overrideWith((ref) async => 0),
        premiumSubscriptionsProvider.overrideWith(
          (ref, userId) => subscriptionRequest.future,
        ),
      ],
      child: const MaterialApp(
        home: Scaffold(body: HomeHeader(userId: 'test', firstName: 'Awa')),
      ),
    ));

    final pendingHeader = tester.widget<Container>(
      find.byKey(const Key('opasseur-home-header')),
    );
    expect((pendingHeader.decoration! as BoxDecoration).color, AppColors.white);
    expect(find.text('Vérification du statut...'), findsOneWidget);
    expect(find.text("O'Passeur Classic"), findsNothing);
    expect(find.text("j'accède à un traitement de VIP"), findsNothing);

    subscriptionRequest.complete([
      {'status': 'ACTIVE', 'currentlyActive': true}
    ]);
    await tester.pumpAndSettle();

    final premiumHeader = tester.widget<Container>(
      find.byKey(const Key('opasseur-home-header')),
    );
    expect(
        (premiumHeader.decoration! as BoxDecoration).color, AppColors.accent);
    expect(find.text("O'Passeur Premium"), findsOneWidget);
  });

  testWidgets('un echec Premium ne presente pas le client comme Classic',
      (tester) async {
    await tester.pumpWidget(ProviderScope(
      overrides: [
        unreadNotificationCountProvider.overrideWith((ref) async => 0),
        premiumSubscriptionsProvider.overrideWith(
          (ref, userId) async => throw Exception('hors ligne'),
        ),
      ],
      child: const MaterialApp(
        home: Scaffold(body: HomeHeader(userId: 'test', firstName: 'Awa')),
      ),
    ));
    await tester.pumpAndSettle();

    final header = tester.widget<Container>(
      find.byKey(const Key('opasseur-home-header')),
    );
    expect((header.decoration! as BoxDecoration).color, AppColors.white);
    expect(find.text('Statut indisponible'), findsOneWidget);
    expect(find.text("O'Passeur Classic"), findsNothing);
    expect(find.text("j'accède à un traitement de VIP"), findsNothing);
  });

  for (final premium in [false, true]) {
    testWidgets(
      'entête ${premium ? 'Premium' : 'Classic'} sur petit écran',
      (tester) async {
        tester.view.physicalSize = const Size(320, 568);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(ProviderScope(
          overrides: [
            unreadNotificationCountProvider.overrideWith((ref) async => 0),
            premiumSubscriptionsProvider.overrideWith(
              (ref, userId) async => premium
                  ? [
                      {'status': 'ACTIVE', 'currentlyActive': true}
                    ]
                  : [],
            ),
          ],
          child: const MaterialApp(
            home: Scaffold(
              body: Column(
                children: [
                  HomeHeader(userId: 'test', firstName: 'Awa'),
                  Expanded(child: SizedBox()),
                ],
              ),
            ),
          ),
        ));
        await tester.pumpAndSettle();

        expect(
          find.text(premium ? "O'Passeur Premium" : "O'Passeur Classic"),
          findsOneWidget,
        );
        expect(find.text('Mon abonnement Premium'), findsNothing);
        expect(
          find.text("j'accède à un traitement de VIP"),
          premium ? findsNothing : findsOneWidget,
        );
        final header = tester.widget<Container>(
          find.byKey(const Key('opasseur-home-header')),
        );
        expect(
          (header.decoration! as BoxDecoration).color,
          premium ? AppColors.accent : AppColors.primary,
        );
        expect(
            tester
                .getSize(find.byKey(const Key('opasseur-home-header')))
                .height,
            lessThan(145));
        expect(tester.takeException(), isNull);
      },
    );
  }
}
