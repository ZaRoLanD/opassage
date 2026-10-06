import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:opassage/core/api/dio_provider.dart';
import 'package:opassage/core/cache/provider_cache.dart';
import 'package:opassage/shared/models/user.dart';
import 'package:opassage/shared/models/user_role.dart';

final premiumSubscriptionsProvider = FutureProvider.autoDispose
    .family<List<Map<String, dynamic>>, String>((ref, userId) async {
  ref.cacheFor(const Duration(seconds: 30));
  final response = await ref.watch(dioProvider).get('/premium/my');
  final body = response.data;
  final data = body is Map ? body['data'] : null;
  if (data is! List) {
    throw const FormatException('Réponse Premium invalide');
  }
  return data
      .whereType<Map>()
      .map((item) => Map<String, dynamic>.from(item))
      .toList(growable: false);
});

bool hasActivePremium(List<Map<String, dynamic>> subscriptions) =>
    subscriptions.any((subscription) =>
        subscription['status'] == 'ACTIVE' &&
        subscription['currentlyActive'] == true);

/// Lance la verification avant la navigation, sans bloquer la connexion si
/// le service Premium est momentanement indisponible.
Future<void> preloadOpasseurPremium(WidgetRef ref, User? user) async {
  if (user == null || !user.roles.contains(UserRole.opasseur)) return;
  try {
    await ref
        .read(premiumSubscriptionsProvider(user.id).future)
        .timeout(const Duration(seconds: 4));
  } catch (_) {
    // L'entete affiche un etat neutre tant que le statut n'est pas connu.
  }
}

final isOpasseurPremiumProvider = Provider.autoDispose<bool>((ref) {
  final user = ref.watch(sessionManagerProvider).currentUser;
  if (user == null || !user.roles.contains(UserRole.opasseur)) {
    return false;
  }
  final subscriptions =
      ref.watch(premiumSubscriptionsProvider(user.id)).valueOrNull;
  return subscriptions != null && hasActivePremium(subscriptions);
});
