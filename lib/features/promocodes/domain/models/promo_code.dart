/// Modèle domaine — code promo ou privilège appartenant à l'utilisateur.
///
/// type: FIXED_PRIVATE / FIXED_PUBLIC (crédit en FCFA, utilisable via un
/// code) ou PERCENTAGE (réduction en %, appliquée automatiquement,
/// affichée comme "Privilège").
class PromoCode {
  final String id;
  final String code;
  final String? title;
  final String? description;
  final String type;
  final double? initialAmount;
  final double? remainingAmount;
  final double? percentageValue;
  final double? maxDiscountAmount;
  final int? maxUsageCount;
  final int? usedCount;
  final DateTime? expiresAt;
  final bool isActive;
  final DateTime createdAt;

  const PromoCode({
    required this.id,
    required this.code,
    this.title,
    this.description,
    required this.type,
    this.initialAmount,
    this.remainingAmount,
    this.percentageValue,
    this.maxDiscountAmount,
    this.maxUsageCount,
    this.usedCount,
    this.expiresAt,
    this.isActive = true,
    required this.createdAt,
  });

  bool get isPercentage => type == 'PERCENTAGE';

  /// Titre affiché — utilise le libellé commercial si renseigné,
  /// sinon retombe sur le code (anciens codes sans title/description).
  String get displayTitle {
    final t = title;
    if (t != null && t.isNotEmpty) return t;
    return isPercentage ? 'Réduction' : code;
  }

  /// Libellé de catégorie tel que défini côté métier :
  /// FIXED_PRIVATE / FIXED_PUBLIC => "Code promo", PERCENTAGE => "Privilège"
  String get categoryLabel => isPercentage ? 'Privilège' : 'Code promo';

  /// Réplique la logique de PromoCodeService.refreshConsumedState côté
  /// backend (le DTO ne renvoie pas isConsumed directement).
  bool get isConsumed {
    if (isPercentage) {
      return maxUsageCount != null && (usedCount ?? 0) >= maxUsageCount!;
    }
    final remaining = remainingAmount;
    return remaining != null && remaining <= 0;
  }

  bool get isExpired =>
      expiresAt != null && expiresAt!.isBefore(DateTime.now());

  bool get isUsable => isActive && !isConsumed && !isExpired;

  String get valueLabel {
    if (isPercentage) {
      final value = percentageValue;
      if (value == null) return '';
      final formatted = value == value.roundToDouble()
          ? value.toInt().toString()
          : value.toString();
      return '$formatted %';
    }

    final amount = remainingAmount ?? initialAmount;
    if (amount == null) return '';
    return '${_formatAmount(amount)} FCFA';
  }

  static String _formatAmount(double amount) {
    final s = amount.round().toString();
    final buf = StringBuffer();
    for (int i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) buf.write(' ');
      buf.write(s[i]);
    }
    return buf.toString();
  }
}
