/// Résultat de POST /promocodes/validate — montant qu'un code peut
/// réellement couvrir sur un paiement donné, calculé côté serveur.
class PromoCodeValidation {
  final bool valid;
  final String code;
  final double applicableAmount;
  final String message;

  const PromoCodeValidation({
    required this.valid,
    required this.code,
    required this.applicableAmount,
    required this.message,
  });

  /// Les coupons PERCENTAGE sont des réductions appliquées à la
  /// réservation, pas des moyens de paiement — le backend les signale
  /// par ce message précis dans PromoCodeValidationResponse.
  bool get isPercentageDiscount => message == 'Réduction valide';
}
