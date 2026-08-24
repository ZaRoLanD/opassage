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
  final bool isDividedBenefit;
  final double? valuePerUse;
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
    this.isDividedBenefit = false,
    this.valuePerUse,
    this.expiresAt,
    this.isActive = true,
    required this.createdAt,
  });

  bool get isPercentage => type == 'PERCENTAGE';

  bool get isCoupon => isPercentage;

  /// Titre affiché — utilise le libellé commercial si renseigné,
  /// sinon retombe sur le code (anciens codes sans title/description).
  String get displayTitle {
    final t = title?.trim();
    if (t != null && t.isNotEmpty) return t;
    return categoryLabel;
  }

  /// Libellé de catégorie tel que défini côté métier :
  /// FIXED_PRIVATE / FIXED_PUBLIC => "Code promo", PERCENTAGE => "Privilège"
  String get categoryLabel =>
      isPercentage ? 'Coupon de r\u00e9duction' : 'Code promo';

  String get issuedAtLabel =>
      'Date d\'\u00e9mission : ${_formatDate(createdAt)}';

  String get detailLabel {
    if (isDividedBenefit) {
      final uses = remainingUses ?? maxUsageCount;
      final unit = isPercentage ? '%' : 'FCFA';
      final perUse = valuePerUse;
      if (perUse != null && uses != null) {
        return '${_formatValue(perUse)} $unit par utilisation - $uses restante${uses > 1 ? 's' : ''}';
      }
    }
    if (isPercentage) {
      final maxDiscount = maxDiscountAmount;
      final maxUses = maxUsageCount;
      if (maxDiscount != null && maxUses != null) {
        return 'Plafond ${_formatAmount(maxDiscount)} FCFA - $maxUses utilisations max';
      }
      if (maxDiscount != null) {
        return 'Plafond ${_formatAmount(maxDiscount)} FCFA';
      }
      if (maxUses != null) {
        return '$maxUses utilisations max';
      }
      return 'Coupon utilisable selon conditions';
    }

    final initial = initialAmount;
    if (initial != null) {
      return 'Montant initial : ${_formatAmount(initial)} FCFA';
    }
    return 'Code utilisable selon conditions';
  }

  /// Réplique la logique de PromoCodeService.refreshConsumedState côté
  /// backend (le DTO ne renvoie pas isConsumed directement).
  bool get isConsumed {
    if (isPercentage || isDividedBenefit) {
      return maxUsageCount != null && (usedCount ?? 0) >= maxUsageCount!;
    }
    final remaining = remainingAmount;
    return remaining != null && remaining <= 0;
  }

  bool get isExpired =>
      expiresAt != null && expiresAt!.isBefore(DateTime.now());

  bool get isUsable => isActive && !isConsumed && !isExpired;

  /// Progression de consommation pour les codes FIXED (0.0 → 1.0),
  /// null pour les PERCENTAGE ou si les montants manquent.
  double? get consumptionRatio {
    if (isPercentage) return null;
    final initial = initialAmount;
    final remaining = remainingAmount;
    if (initial == null || remaining == null || initial <= 0) return null;
    return (remaining / initial).clamp(0.0, 1.0);
  }

  /// Nombre d'utilisations restantes pour les PERCENTAGE, null si illimité.
  int? get remainingUses {
    if ((!isPercentage && !isDividedBenefit) || maxUsageCount == null) {
      return null;
    }
    final remaining = maxUsageCount! - (usedCount ?? 0);
    return remaining < 0 ? 0 : remaining;
  }

  /// Jours restants avant expiration, null si pas d'expiration.
  int? get daysUntilExpiry {
    final e = expiresAt;
    if (e == null) return null;
    return e.difference(DateTime.now()).inDays;
  }

  /// Expire dans 7 jours ou moins — à mettre en avant visuellement.
  bool get isExpiringSoon {
    final days = daysUntilExpiry;
    return days != null && days >= 0 && days <= 7;
  }

  String get remainingLabel {
    if (isPercentage) return valueLabel;
    final remaining = remainingAmount;
    final initial = initialAmount;
    if (remaining == null) return valueLabel;
    if (initial == null || initial == remaining) {
      return '${_formatAmount(remaining)} FCFA';
    }
    return '${_formatAmount(remaining)} / ${_formatAmount(initial)} FCFA';
  }

  String get valueLabel {
    if (isDividedBenefit && valuePerUse != null) {
      return isPercentage
          ? '${_formatValue(valuePerUse!)} %'
          : '${_formatAmount(valuePerUse!)} FCFA';
    }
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

  static String _formatDate(DateTime date) {
    String two(int value) => value.toString().padLeft(2, '0');
    return '${two(date.day)}/${two(date.month)}/${date.year}';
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

  static String _formatValue(double value) => value == value.roundToDouble()
      ? value.toInt().toString()
      : value.toStringAsFixed(2);
}
