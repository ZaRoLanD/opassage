import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opassage/features/hote/domain/models/host_models.dart';
import 'package:opassage/features/hote/presentation/widgets/host_guest_review_sheet.dart';
import 'package:opassage/features/reviews/domain/models/review.dart';
import 'package:opassage/features/reviews/presentation/providers/review_providers.dart';

void main() {
  test('une réservation terminée lit le statut de son avis hôtelier', () {
    final reservation = HostReservation.fromJson({
      'id': 'reservation-1',
      'reservationNumber': 'RES-1',
      'roomName': 'Suite',
      'establishmentName': 'Hôtel Test',
      'opasseurName': 'Awa',
      'status': 'COMPLETED',
      'totalAmount': 20000,
      'paidAmount': 20000,
      'hostReviewSubmitted': true,
    });

    expect(reservation.hostReviewSubmitted, isTrue);
  });

  testWidgets('la note et le commentaire sont requis avant l’envoi', (
    tester,
  ) async {
    HostGuestReviewDraft? result;
    await tester.pumpWidget(ProviderScope(
      overrides: [
        hostGuestReviewSuggestionsProvider.overrideWith((ref, rating) async =>
            rating == 4
                ? [
                    const ReviewSuggestion(
                        id: 'one', rating: 4, text: 'Client ponctuel')
                  ]
                : []),
      ],
      child: MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () async => result = await showHostGuestReviewSheet(
                context,
                clientName: 'Awa',
              ),
              child: const Text('Ouvrir'),
            ),
          ),
        ),
      ),
    ));

    await tester.tap(find.text('Ouvrir'));
    await tester.pumpAndSettle();
    final sendButton = find.text('Envoyer l’avis');
    expect(
        tester
            .widget<FilledButton>(find.ancestor(
              of: sendButton,
              matching: find.byType(FilledButton),
            ))
            .onPressed,
        isNull);

    await tester.tap(find.byTooltip('4 étoiles'));
    await tester.pumpAndSettle();
    expect(find.text('Client ponctuel'), findsOneWidget);
    await tester.tap(find.text('Client ponctuel'));
    await tester.pump();
    await tester.tap(sendButton);
    await tester.pumpAndSettle();

    expect(result?.rating, 4);
    expect(result?.comment, 'Client ponctuel');
  });

  testWidgets('les propositions suivent la note choisie', (tester) async {
    await tester.pumpWidget(ProviderScope(
      overrides: [
        hostGuestReviewSuggestionsProvider.overrideWith((ref, rating) async => [
              ReviewSuggestion(
                  id: '$rating', rating: rating, text: 'Avis $rating')
            ]),
      ],
      child: MaterialApp(
        home: Scaffold(
          body: Builder(
              builder: (context) => ElevatedButton(
                    onPressed: () =>
                        showHostGuestReviewSheet(context, clientName: 'Awa'),
                    child: const Text('Ouvrir'),
                  )),
        ),
      ),
    ));

    await tester.tap(find.text('Ouvrir'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('5 étoiles'));
    await tester.pumpAndSettle();
    expect(find.text('Avis 5'), findsOneWidget);

    await tester.tap(find.byTooltip('2 étoiles'));
    await tester.pumpAndSettle();
    expect(find.text('Avis 5'), findsNothing);
    expect(find.text('Avis 2'), findsOneWidget);
  });
}
