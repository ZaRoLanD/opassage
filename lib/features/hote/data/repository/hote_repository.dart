import 'package:opassage/features/hote/data/datasource/hote_remote_datasource.dart';
import 'package:opassage/features/hote/domain/models/host_models.dart';

class HoteRepository {
  final HoteRemoteDatasource _datasource;

  HoteRepository(this._datasource);

  Future<List<EstablishmentFeatureOption>> getEstablishmentFeatures() async =>
      (await _datasource.getEstablishmentFeatures())
          .map(EstablishmentFeatureOption.fromJson)
          .toList(growable: false);

  Future<List<RoomFeatureOption>> getRoomFeatures() async =>
      (await _datasource.getRoomFeatures())
          .map(RoomFeatureOption.fromJson)
          .toList(growable: false);

  Future<String> createEstablishment(Map<String, dynamic> payload) =>
      _datasource.createEstablishment(payload);

  Future<String?> findMyEstablishmentIdByName(String name) async {
    final normalizedName = name.trim().toLowerCase();
    final establishments =
        await _datasource.getMyEstablishments(page: 0, size: 100);

    for (final establishment in establishments) {
      final candidate = establishment['name']?.toString().trim().toLowerCase();
      if (candidate == normalizedName) {
        return establishment['id']?.toString();
      }
    }
    return null;
  }

  Future<void> setEstablishmentFeatures(
          String establishmentId, List<Map<String, dynamic>> payload) =>
      _datasource.setEstablishmentFeatures(establishmentId, payload);

  Future<void> uploadEstablishmentPhotos(
          String establishmentId, List<String> filePaths) =>
      _datasource.uploadEstablishmentPhotos(establishmentId, filePaths);

  Future<List<HostRoom>> getMyRooms({
    int page = 0,
    int size = 20,
  }) async =>
      (await _datasource.getMyRooms(page: page, size: size))
          .map(HostRoom.fromJson)
          .toList(growable: false);

  Future<WalletBalance> getWalletBalance() async =>
      WalletBalance.fromJson(await _datasource.getWalletBalance());

  Future<HostDashboard> getDashboard() async =>
      HostDashboard.fromJson(await _datasource.getDashboard());

  Future<List<WithdrawalMethod>> getWithdrawalMethods() async =>
      (await _datasource.getWithdrawalMethods())
          .map(WithdrawalMethod.fromJson)
          .toList(growable: false);

  Future<void> createWithdrawal(Map<String, dynamic> payload) =>
      _datasource.createWithdrawal(payload);

  Future<WithdrawalProfile> getWithdrawalProfile() async =>
      WithdrawalProfile.fromJson(await _datasource.getWithdrawalProfile());

  Future<WithdrawalProfile> lockWithdrawalProfile(
          Map<String, dynamic> payload) async =>
      WithdrawalProfile.fromJson(
          await _datasource.lockWithdrawalProfile(payload));

  Future<List<WalletTransaction>> getWalletTransactions({
    int page = 0,
    int size = 20,
  }) async =>
      (await _datasource.getWalletTransactions(page: page, size: size))
          .map(WalletTransaction.fromJson)
          .toList(growable: false);

  Future<HostStats> getStats() async =>
      HostStats.fromJson(await _datasource.getStats());

  Future<List<HostEstablishment>> getMyEstablishments({
    int page = 0,
    int size = 20,
  }) async =>
      (await _datasource.getMyEstablishments(page: page, size: size))
          .map(HostEstablishment.fromJson)
          .toList(growable: false);

  Future<HostEstablishment> getEstablishment(String id) async =>
      HostEstablishment.fromJson(await _datasource.getEstablishment(id));

  Future<HostEstablishment> updateEstablishment(
    String id,
    Map<String, dynamic> payload,
  ) async =>
      HostEstablishment.fromJson(
        await _datasource.updateEstablishment(id, payload),
      );

  Future<HostEstablishment> resubmitEstablishment(String id) async =>
      HostEstablishment.fromJson(
        await _datasource.resubmitEstablishment(id),
      );

  Future<void> deleteEstablishment(String id) =>
      _datasource.deleteEstablishment(id);

  Future<HostRoom> createRoom(
    String establishmentId,
    Map<String, dynamic> payload,
  ) async =>
      HostRoom.fromJson(
        await _datasource.createRoom(establishmentId, payload),
      );

  Future<HostRoom> updateRoom(
    String roomId,
    Map<String, dynamic> payload,
  ) async =>
      HostRoom.fromJson(
        await _datasource.updateRoom(roomId, payload),
      );

  Future<void> toggleRoomAvailability(String roomId) =>
      _datasource.toggleRoomAvailability(roomId);

  Future<void> deleteRoom(String roomId) => _datasource.deleteRoom(roomId);

  Future<void> uploadRoomPhotos(String roomId, List<String> filePaths) =>
      _datasource.uploadRoomPhotos(roomId, filePaths);

  Future<void> deleteRoomPhoto(String roomId, String photoId) =>
      _datasource.deleteRoomPhoto(roomId, photoId);

  Future<void> updateRoomFeatures(
    String roomId,
    List<Map<String, dynamic>> payload,
  ) =>
      _datasource.updateRoomFeatures(roomId, payload);

  Future<List<HostReservation>> getReservations({
    int page = 0,
    int size = 20,
    String? status,
    String? search,
  }) async =>
      (await _datasource.getReservations(
        page: page,
        size: size,
        status: status,
        search: search,
      ))
          .map(HostReservation.fromJson)
          .toList(growable: false);

  Future<void> approve(String reservationId) =>
      _datasource.approve(reservationId);

  Future<void> reject(String reservationId, {String? comment}) =>
      _datasource.reject(reservationId, comment: comment);

  Future<void> reviewOpasseur({
    required String reservationId,
    required int rating,
    required String comment,
  }) =>
      _datasource.reviewOpasseur(
        reservationId: reservationId,
        rating: rating,
        comment: comment,
      );

  Future<QrCheckInPreview> previewQr(String token) async =>
      QrCheckInPreview.fromJson(await _datasource.previewQr(token));

  Future<String> scanQr(String token) => _datasource.scanQr(token);
}
