import 'package:opassage/features/sponsorship/data/datasource/sponsorship_remote_datasource.dart';
import 'package:opassage/features/sponsorship/domain/models/active_sponsorship.dart';
import 'package:opassage/features/sponsorship/domain/models/sponsorship_models.dart';

class SponsorshipRepository {
  final SponsorshipRemoteDatasource _datasource;

  SponsorshipRepository(this._datasource);

  Future<List<ActiveSponsorship>> getActiveSponsorships({String? city}) async {
    final items = await _datasource.getActiveSponsorships(city: city);
    return items.map(_fromJson).toList(growable: false)
      ..sort((a, b) => a.position.compareTo(b.position));
  }

  Future<List<SponsorshipAvailability>> getAvailability({
    required int year,
    required int month,
    required String roomId,
  }) async =>
      (await _datasource.getAvailability(
        year: year,
        month: month,
        roomId: roomId,
      ))
          .map(SponsorshipAvailability.fromJson)
          .toList(growable: false)
        ..sort((a, b) => a.position.compareTo(b.position));

  Future<List<HostSponsorship>> getMySponsorships() async =>
      (await _datasource.getMySponsorships())
          .map(HostSponsorship.fromJson)
          .toList(growable: false);

  Future<HostSponsorship> createSponsorship({
    required String roomId,
    required int position,
    required int year,
    required int month,
    required String provider,
  }) async =>
      HostSponsorship.fromJson(await _datasource.createSponsorship({
        'roomId': roomId,
        'position': position,
        'year': year,
        'month': month,
        'provider': provider,
      }));

  ActiveSponsorship _fromJson(Map<String, dynamic> j) {
    return ActiveSponsorship(
      position: _toInt(j['position']) ?? 0,
      roomId: j['roomId']?.toString() ?? '',
      roomName: j['roomName']?.toString() ?? '',
      roomCoverPhotoUrl: j['roomCoverPhotoUrl']?.toString(),
      establishmentId: j['establishmentId']?.toString() ?? '',
      establishmentName: j['establishmentName']?.toString() ?? '',
      establishmentType: j['establishmentType']?.toString() ?? '',
      city: j['city']?.toString() ?? '',
      neighborhood: j['neighborhood']?.toString() ?? '',
      pricingType: j['pricingType']?.toString(),
      durationValue: _toInt(j['durationValue']),
      startTime: j['startTime']?.toString(),
      endTime: j['endTime']?.toString(),
      weekdayPrice: _toDouble(j['weekdayPrice']),
      averageRating: _toDouble(j['averageRating']),
      reviewCount: _toInt(j['reviewCount']) ?? 0,
    );
  }

  int? _toInt(dynamic v) {
    if (v == null) return null;
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse(v.toString());
  }

  double? _toDouble(dynamic v) {
    if (v == null) return null;
    if (v is num) return v.toDouble();
    return double.tryParse(v.toString());
  }
}
