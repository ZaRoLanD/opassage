import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:opassage/core/api/dio_provider.dart';
import 'package:opassage/features/room/data/datasource/room_remote_datasource.dart';
import 'package:opassage/features/room/data/repository/room_repository.dart';
import 'package:opassage/features/room/domain/models/room_detail.dart';

final roomDatasourceProvider = Provider<RoomRemoteDatasource>((ref) {
  return RoomRemoteDatasource(ref.watch(dioProvider));
});

final roomRepositoryProvider = Provider<RoomRepository>((ref) {
  return RoomRepository(ref.watch(roomDatasourceProvider));
});

/// FutureProvider.family : chargé par roomId, mis en cache automatiquement.
final roomDetailProvider =
    FutureProvider.family<RoomDetail, String>((ref, roomId) async {
  return ref.watch(roomRepositoryProvider).getRoomById(roomId);
});
