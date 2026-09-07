import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:opassage/core/cache/timed_memory_cache.dart';

void main() {
  test('retourne une valeur tant que le TTL n est pas expiré', () {
    var now = DateTime(2026);
    final cache = TimedMemoryCache<String, int>(
      ttl: const Duration(minutes: 1),
      maxEntries: 2,
      clock: () => now,
    );

    cache.put('rooms', 12);
    now = now.add(const Duration(seconds: 59));
    expect(cache.get('rooms'), 12);

    now = now.add(const Duration(seconds: 1));
    expect(cache.get('rooms'), isNull);
  });

  test('fusionne deux chargements simultanés de la même clé', () async {
    final cache = TimedMemoryCache<String, int>(
      ttl: const Duration(minutes: 1),
      maxEntries: 2,
    );
    final completer = Completer<int>();
    var calls = 0;

    Future<int> loader() {
      calls++;
      return completer.future;
    }

    final first = cache.getOrLoad('rooms', loader);
    final second = cache.getOrLoad('rooms', loader);
    completer.complete(8);

    expect(await first, 8);
    expect(await second, 8);
    expect(calls, 1);
  });

  test('supprime la valeur la moins récemment utilisée', () {
    final cache = TimedMemoryCache<String, int>(
      ttl: const Duration(minutes: 1),
      maxEntries: 2,
    );

    cache.put('a', 1);
    cache.put('b', 2);
    expect(cache.get('a'), 1);
    cache.put('c', 3);

    expect(cache.get('b'), isNull);
    expect(cache.get('a'), 1);
    expect(cache.get('c'), 3);
  });
}
