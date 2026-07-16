import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:opassage/core/api/dio_provider.dart';
import 'package:opassage/core/cache/provider_cache.dart';
import 'package:opassage/features/favorites/data/datasource/favorite_remote_datasource.dart';
import 'package:opassage/features/favorites/data/repository/favorite_repository.dart';
import 'package:opassage/features/home/domain/models/home_room.dart';

final favoriteDatasourceProvider = Provider<FavoriteRemoteDatasource>((ref) {
  return FavoriteRemoteDatasource(ref.watch(dioProvider));
});

final favoriteRepositoryProvider = Provider<FavoriteRepository>((ref) {
  return FavoriteRepository(ref.watch(favoriteDatasourceProvider));
});

/// Statut favori d'une chambre précise (utilisé par RoomDetailPage).
final isFavoriteProvider =
    FutureProvider.family.autoDispose<bool, String>((ref, roomId) {
  ref.cacheFor(const Duration(minutes: 2));
  return ref.watch(favoriteRepositoryProvider).isFavorite(roomId);
});

/// Liste des chambres favorites de l'utilisateur (utilisé par FavoritesPage).
final favoritesListProvider = FutureProvider.autoDispose<List<HomeRoom>>((ref) {
  ref.cacheFor(const Duration(minutes: 1));
  return ref.watch(favoriteRepositoryProvider).getFavorites();
});
