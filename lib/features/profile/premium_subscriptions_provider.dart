import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:opassage/core/api/dio_provider.dart';
import 'package:opassage/core/cache/provider_cache.dart';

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
