/// Résultat d'un processDeposit passé par une passerelle différée :
/// Wave ou Djamo Business (passerelle + webhook), ou Djamo manuel
/// (lien + montant attendu + déclaration). Null côté repository quand
/// le paiement a été confirmé immédiatement (simulation / promo seul).
class DepositInitiation {
  final String paymentId;
  final String provider;
  final String? paymentUrl;

  /// Djamo manuel uniquement : montant exact à envoyer via le lien
  /// (acompte restant + delta d'unicité calculé par le backend).
  final double? expectedAmount;

  /// Djamo manuel uniquement : true si une déclaration a déjà été
  /// envoyée pour ce paiement (reprise d'un paiement en cours).
  final bool declared;

  const DepositInitiation({
    required this.paymentId,
    required this.provider,
    this.paymentUrl,
    this.expectedAmount,
    this.declared = false,
  });

  bool get isDjamo => provider == 'DJAMO';

  bool get isManualDjamo => isDjamo && expectedAmount != null;
}
