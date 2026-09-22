import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opassage/core/theme/app_theme.dart';
import 'package:opassage/features/home/presentation/widgets/home_header.dart';
import 'package:opassage/features/notifications/presentation/providers/notification_providers.dart';
import 'package:opassage/features/profile/premium_subscriptions_provider.dart';

void main() {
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
              body: HomeHeader(userId: 'test', firstName: 'Awa'),
            ),
          ),
        ));
        await tester.pumpAndSettle();

        expect(
          find.text(premium ? "O'Passeur Premium" : "O'Passeur Classic"),
          findsOneWidget,
        );
        final header = tester.widget<Container>(
          find.byKey(const Key('opasseur-home-header')),
        );
        expect(
          (header.decoration! as BoxDecoration).color,
          premium ? AppColors.accent : AppColors.primary,
        );
        expect(tester.takeException(), isNull);
      },
    );
  }
}
