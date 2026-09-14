import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:opassage/features/promocodes/domain/models/promo_code.dart';
import 'package:opassage/features/promocodes/domain/models/promo_code_usage.dart';
import 'package:opassage/features/promocodes/presentation/pages/promo_codes_page.dart';
import 'package:opassage/features/promocodes/presentation/providers/promo_code_providers.dart';

void main() {
  setUpAll(() => initializeDateFormatting('fr_FR'));

  Future<void> useSmallPhone(WidgetTester tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  testWidgets('les cartes actives et utilisées tiennent sur un petit écran', (
    tester,
  ) async {
    await useSmallPhone(tester);
    final activeCode = PromoCode(
      id: 'active',
      code: 'BIENVENUE-TRES-LONG-CODE-2026',
      title: 'Un privilège avec un titre volontairement très long',
      description:
          'Une description assez longue pour vérifier la carte compacte.',
      type: 'FIXED_PRIVATE',
      initialAmount: 9999999,
      remainingAmount: 9999999,
      expiresAt: DateTime.now().add(const Duration(days: 12)),
      createdAt: DateTime(2026, 9, 1),
    );
    const usage = PromoCodeUsage(
      id: 'usage',
      promoCode: 'BIENVENUE-TRES-LONG-CODE-2026',
      reservationNumber: 'RESERVATION-TRES-LONGUE-123456789',
      amountApplied: 9999999,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          myPromoCodesProvider.overrideWith((ref) async => [activeCode]),
          myPromoCodeHistoryProvider.overrideWith((ref) async => [usage]),
        ],
        child: const MaterialApp(home: PromoCodesPage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('active-promo-card')), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Utilisés'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('promo-usage-card')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('une carte expirée tient sur un petit écran', (tester) async {
    await useSmallPhone(tester);
    final expiredCode = PromoCode(
      id: 'expired',
      code: 'ANCIEN-TRES-LONG-CODE-2026',
      title: 'Ancien privilège au nom particulièrement long',
      type: 'FIXED_PRIVATE',
      initialAmount: 9999999,
      remainingAmount: 9999999,
      expiresAt: DateTime.now().subtract(const Duration(days: 1)),
      createdAt: DateTime(2026, 8, 1),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          myPromoCodesProvider.overrideWith((ref) async => [expiredCode]),
          myPromoCodeHistoryProvider.overrideWith((ref) async => []),
        ],
        child: const MaterialApp(home: PromoCodesPage()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Utilisés'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('expired-promo-card')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
