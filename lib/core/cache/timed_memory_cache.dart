import 'dart:collection';

typedef CacheClock = DateTime Function();

/// Cache mémoire borné avec expiration et déduplication des chargements.
class TimedMemoryCache<K, V> {
  final Duration ttl;
  final int maxEntries;
  final CacheClock _clock;
  final LinkedHashMap<K, _CacheEntry<V>> _entries = LinkedHashMap();
  final Map<K, Future<V>> _inFlight = {};

  TimedMemoryCache({
    required this.ttl,
    required this.maxEntries,
    CacheClock? clock,
  })  : assert(maxEntries > 0),
        _clock = clock ?? DateTime.now;

  V? get(K key) {
    final entry = _entries.remove(key);
    if (entry == null) return null;
    if (_clock().difference(entry.createdAt) >= ttl) return null;

    // Réinsérer la valeur pour maintenir un ordre LRU.
    _entries[key] = entry;
    return entry.value;
  }

  Future<V> getOrLoad(K key, Future<V> Function() loader) {
    final cached = get(key);
    if (cached != null) return Future.value(cached);

    final existing = _inFlight[key];
    if (existing != null) return existing;

    final request = Future.sync(loader).then((value) {
      put(key, value);
      return value;
    }).whenComplete(() {
      _inFlight.remove(key);
    });
    _inFlight[key] = request;
    return request;
  }

  void put(K key, V value) {
    _entries.remove(key);
    _entries[key] = _CacheEntry(value, _clock());
    while (_entries.length > maxEntries) {
      _entries.remove(_entries.keys.first);
    }
  }

  void clear() {
    _entries.clear();
  }
}

class _CacheEntry<V> {
  final V value;
  final DateTime createdAt;

  const _CacheEntry(this.value, this.createdAt);
}
