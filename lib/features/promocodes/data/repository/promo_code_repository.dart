import 'package:opassage/features/promocodes/data/datasource/promo_code_remote_datasource.dart';
import 'package:opassage/features/promocodes/domain/models/promo_code.dart';

class PromoCodeRepository {
  final PromoCodeRemoteDatasource _datasource;

  PromoCodeRepository(this._datasource);

  Future<List<PromoCode>> getMyPromoCodes() async {
    final items = await _datasource.getMyPromoCodes();
    return items.map(_fromJson).toList(growable: false);
  }

  Future<PromoCode> previewCode(String code) async {
    final json = await _datasource.previewCode(code);
    return _fromJson(json);
  }

  PromoCode _fromJson(Map<String, dynamic> j) {
    return PromoCode(
      id: j['id']?.toString() ?? '',
      code: j['code']?.toString() ?? '',
      title: j['title']?.toString(),
      description: j['description']?.toString(),
      type: j['type']?.toString() ?? 'FIXED_PRIVATE',
      initialAmount: _toDouble(j['initialAmount']),
      remainingAmount: _toDouble(j['remainingAmount']),
      percentageValue: _toDouble(j['percentageValue']),
      maxDiscountAmount: _toDouble(j['maxDiscountAmount']),
      maxUsageCount: _toInt(j['maxUsageCount']),
      usedCount: _toInt(j['usedCount']),
      expiresAt: j['expiresAt'] != null
          ? DateTime.tryParse(j['expiresAt'].toString())
          : null,
      isActive: j['isActive'] as bool? ?? true,
      createdAt:
          DateTime.tryParse(j['createdAt']?.toString() ?? '') ?? DateTime.now(),
    );
  }

  double? _toDouble(dynamic v) {
    if (v == null) return null;
    if (v is num) return v.toDouble();
    return double.tryParse(v.toString());
  }

  int? _toInt(dynamic v) {
    if (v == null) return null;
    if (v is num) return v.toInt();
    return int.tryParse(v.toString());
  }
}
