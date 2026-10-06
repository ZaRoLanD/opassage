import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_core_platform_interface/test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opassage/features/auth/presentation/pages/login_page.dart';
import 'package:opassage/features/auth/presentation/pages/account_verification_page.dart';
import 'package:opassage/features/auth/presentation/pages/registration_contact_page.dart';
import 'package:opassage/features/auth/presentation/pages/register_role_page.dart';
import 'package:opassage/features/auth/domain/models/registration_draft.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setupFirebaseCoreMocks();

  setUpAll(Firebase.initializeApp);

  Future<void> useSmallPhone(WidgetTester tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  testWidgets('registration contact page fits a small phone', (tester) async {
    await useSmallPhone(tester);
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(home: RegistrationContactPage()),
      ),
    );
    await tester.pump();

    expect(find.text('Bienvenue,'), findsOneWidget);
    expect(find.text('Suivant'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('login contact page fits a small phone', (tester) async {
    await useSmallPhone(tester);
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(home: LoginPage()),
      ),
    );
    await tester.pump();

    expect(find.text('Bienvenue,'), findsOneWidget);
    expect(find.text('S’inscrire'), findsOneWidget);
    expect(find.text('Suivant'), findsOneWidget);
    expect(find.bySemanticsLabel('Continuer avec Google'), findsOneWidget);
    expect(find.bySemanticsLabel('Continuer avec Facebook'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('OTP page fits a small phone', (tester) async {
    await useSmallPhone(tester);
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: AccountVerificationPage(
            registrationDraft: RegistrationDraft(
              channel: 'SMS',
              purpose: 'REGISTRATION',
              destination: '+2250707070707',
              challengeId: 'challenge-id',
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Commençons ton inscription'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('role choice page fits a small phone', (tester) async {
    await useSmallPhone(tester);
    await tester.pumpWidget(
      const MaterialApp(
        home: RegisterRolePage(
          draft: RegistrationDraft(
            channel: 'EMAIL',
            destination: 'client@example.com',
            verificationToken: 'verified-token',
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Quel est ton statut ?'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
