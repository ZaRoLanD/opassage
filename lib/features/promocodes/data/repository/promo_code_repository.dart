import 'package:opassage/features/promocodes/data/datasource/promo_code_remote_datasource.dart';
import 'package:opassage/features/promocodes/domain/models/promo_code.dart';
import 'package:opassage/features/promocodes/domain/models/promo_code_usage.dart';
import 'package:opassage/features/promocodes/domain/models/promo_code_validation.dart';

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

  Future<PromoCodeValidation> validateCode({
    required String code,
    required double amountToPay,
  }) async {
    final j = await _datasource.validateCode(
      code: code,
      amountToPay: amountToPay,
    );
    return PromoCodeValidation(
      valid: j['valid'] as bool? ?? false,
      code: j['code']?.toString() ?? code,
      applicableAmount: _toDouble(j['applicableAmount']) ?? 0,
      message: j['message']?.toString() ?? '',
    );
  }

  Future<List<PromoCodeUsage>> getMyHistory() async {
    final items = await _datasource.getMyHistory();
    return items.map(_usageFromJson).toList(growable: false);
  }

  PromoCodeUsage _usageFromJson(Map<String, dynamic> j) {
    return PromoCodeUsage(
      id: j['id']?.toString() ?? '',
      promoCode: j['promoCode']?.toString() ?? '',
      reservationNumber: j['reservationNumber']?.toString(),
      amountApplied: _toDouble(j['amountApplied']) ?? 0,
      refundedAt: j['refundedAt'] != null
          ? DateTime.tryParse(j['refundedAt'].toString())
          : null,
      usedAt: j['usedAt'] != null
          ? DateTime.tryParse(j['usedAt'].toString())
          : null,
    );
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
      isDividedBenefit: j['isDividedBenefit'] as bool? ?? false,
      valuePerUse: _toDouble(j['valuePerUse']),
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
