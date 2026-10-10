import 'package:flutter_test/flutter_test.dart';
import 'package:opassage/features/reviews/data/review_prompt_tracker.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('ne propose automatiquement un même séjour qu’une seule fois', () async {
    final tracker = ReviewPromptTracker();

    expect(
      await tracker.claimAutomaticPrompt(
        userId: 'opasseur-1',
        reservationId: 'sejour-1',
      ),
      isTrue,
    );
    expect(
      await ReviewPromptTracker().claimAutomaticPrompt(
        userId: 'opasseur-1',
        reservationId: 'sejour-1',
      ),
      isFalse,
    );
  });

  test('garde le rappel indépendant pour chaque séjour et compte', () async {
    final tracker = ReviewPromptTracker();

    expect(
      await tracker.claimAutomaticPrompt(
        userId: 'opasseur-1',
        reservationId: 'sejour-1',
      ),
      isTrue,
    );
    expect(
      await tracker.claimAutomaticPrompt(
        userId: 'opasseur-1',
        reservationId: 'sejour-2',
      ),
      isTrue,
    );
    expect(
      await tracker.claimAutomaticPrompt(
        userId: 'opasseur-2',
        reservationId: 'sejour-1',
      ),
      isTrue,
    );
  });
}
