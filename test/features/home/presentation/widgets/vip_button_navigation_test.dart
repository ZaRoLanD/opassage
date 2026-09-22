import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:opassage/core/router/app_router.dart';
import 'package:opassage/features/home/presentation/widgets/home_header.dart';
import 'package:opassage/features/notifications/presentation/providers/notification_providers.dart';
import 'package:opassage/features/profile/premium_subscriptions_provider.dart';

void main() {
  testWidgets('le bouton VIP ouvre la page O’Passeur Premium', (tester) async {
    final router = GoRouter(routes: [
      GoRoute(
        path: '/',
        builder: (_, __) => const Scaffold(
          body: HomeHeader(userId: 'test', firstName: 'Awa'),
        ),
      ),
      GoRoute(
        path: AppRoutes.premium,
        builder: (_, __) => const Scaffold(body: Text('Page Premium')),
      ),
    ]);
    addTearDown(router.dispose);

    await tester.pumpWidget(ProviderScope(
      overrides: [
        unreadNotificationCountProvider.overrideWith((ref) async => 0),
        premiumSubscriptionsProvider.overrideWith((ref, userId) async => []),
      ],
      child: MaterialApp.router(routerConfig: router),
    ));

    await tester.tap(find.text("j'accède à un\ntraitement de VIP"));
    await tester.pumpAndSettle();

    expect(find.text('Page Premium'), findsOneWidget);
  });
}
