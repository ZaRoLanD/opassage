import 'package:shared_preferences/shared_preferences.dart';

/// Réserve l'ouverture automatique de l'avis une seule fois par séjour et par compte.
class ReviewPromptTracker {
  Future<bool> claimAutomaticPrompt({
    required String userId,
    required String reservationId,
  }) async {
    if (userId.isEmpty || reservationId.isEmpty) return false;

    final preferences = await SharedPreferences.getInstance();
    final key = 'review_prompt_seen_${userId}_$reservationId';
    if (preferences.getBool(key) == true) return false;
    return preferences.setBool(key, true);
  }
}
