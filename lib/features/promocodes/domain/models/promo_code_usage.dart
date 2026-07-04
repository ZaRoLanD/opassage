/// Modèle domaine — une utilisation passée d'un code promo,
/// mappé depuis GET /promocodes/my/history (table promo_code_usages).
class PromoCodeUsage {
  final String id;
  final String promoCode;
  final String? reservationNumber;
  final double amountApplied;
  final DateTime? refundedAt;
  final DateTime? usedAt;

  const PromoCodeUsage({
    required this.id,
    required this.promoCode,
    this.reservationNumber,
    required this.amountApplied,
    this.refundedAt,
    this.usedAt,
  });

  bool get isRefunded => refundedAt != null;

  String get amountLabel {
    final s = amountApplied.round().toString();
    final buf = StringBuffer();
    for (int i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) buf.write(' ');
      buf.write(s[i]);
    }
    return '${buf.toString()} FCFA';
  }
}
