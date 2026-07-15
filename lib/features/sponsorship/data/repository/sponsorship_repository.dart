import 'package:opassage/features/sponsorship/data/datasource/sponsorship_remote_datasource.dart';
import 'package:opassage/features/sponsorship/domain/models/active_sponsorship.dart';

class SponsorshipRepository {
  final SponsorshipRemoteDatasource _datasource;

  SponsorshipRepository(this._datasource);

  Future<List<ActiveSponsorship>> getActiveSponsorships() async {
    final items = await _datasource.getActiveSponsorships();
    return items.map(_fromJson).toList(growable: false)
      ..sort((a, b) => a.position.compareTo(b.position));
  }

  ActiveSponsorship _fromJson(Map<String, dynamic> j) {
    return ActiveSponsorship(
      position: _toInt(j['position']) ?? 0,
      roomId: j['roomId']?.toString() ?? '',
      roomName: j['roomName']?.toString() ?? '',
      roomCoverPhotoUrl: j['roomCoverPhotoUrl']?.toString(),
      establishmentName: j['establishmentName']?.toString() ?? '',
      city: j['city']?.toString() ?? '',
      neighborhood: j['neighborhood']?.toString() ?? '',
    );
  }

  int? _toInt(dynamic v) {
    if (v == null) return null;
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse(v.toString());
  }
}
