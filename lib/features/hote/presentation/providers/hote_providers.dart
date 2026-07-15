import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:opassage/core/api/dio_provider.dart';
import 'package:opassage/features/hote/data/datasource/hote_remote_datasource.dart';
import 'package:opassage/features/hote/data/repository/hote_repository.dart';
import 'package:opassage/features/hote/domain/models/host_models.dart';

final hoteDatasourceProvider = Provider<HoteRemoteDatasource>((ref) {
  return HoteRemoteDatasource(ref.watch(dioProvider));
});

final hoteRepositoryProvider = Provider<HoteRepository>((ref) {
  return HoteRepository(ref.watch(hoteDatasourceProvider));
});

final hoteWalletBalanceProvider =
    FutureProvider.autoDispose<WalletBalance>((ref) {
  return ref.watch(hoteRepositoryProvider).getWalletBalance();
});

final hoteWalletTransactionsProvider =
    FutureProvider.autoDispose<List<WalletTransaction>>((ref) {
  return ref.watch(hoteRepositoryProvider).getWalletTransactions();
});

final hoteWithdrawalMethodsProvider =
    FutureProvider.autoDispose<List<WithdrawalMethod>>((ref) {
  return ref.watch(hoteRepositoryProvider).getWithdrawalMethods();
});

final hoteStatsProvider = FutureProvider.autoDispose<HostStats>((ref) {
  return ref.watch(hoteRepositoryProvider).getStats();
});

final hoteEstablishmentsProvider =
    FutureProvider.autoDispose<List<HostEstablishment>>((ref) {
  return ref.watch(hoteRepositoryProvider).getMyEstablishments();
});

final hoteEstablishmentDetailProvider =
    FutureProvider.autoDispose.family<HostEstablishment, String>((ref, id) {
  return ref.watch(hoteRepositoryProvider).getEstablishment(id);
});

final hoteReservationsProvider =
    FutureProvider.autoDispose<List<HostReservation>>((ref) {
  return ref.watch(hoteRepositoryProvider).getReservations();
});

final hoteRoomsProvider =
    FutureProvider.autoDispose<List<HostRoom>>((ref) {
  return ref.watch(hoteRepositoryProvider).getMyRooms();
});

final establishmentFeaturesProvider =
    FutureProvider.autoDispose<List<EstablishmentFeatureOption>>((ref) {
  return ref.watch(hoteRepositoryProvider).getEstablishmentFeatures();
});

final roomFeaturesProvider =
    FutureProvider.autoDispose<List<RoomFeatureOption>>((ref) {
  return ref.watch(hoteRepositoryProvider).getRoomFeatures();
});
