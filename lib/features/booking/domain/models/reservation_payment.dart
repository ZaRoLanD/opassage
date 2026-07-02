class ReservationPayment {
  final String id;
  final String paymentReference;
  final String? reservationId;
  final String? reservationNumber;
  final String? userId;
  final double amount;
  final String? provider;
  final String? paymentType;
  final String? status;
  final String? transactionReference;
  final String? providerTransactionId;
  final String? providerResponse;
  final DateTime? paidAt;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const ReservationPayment({
    required this.id,
    required this.paymentReference,
    this.reservationId,
    this.reservationNumber,
    this.userId,
    required this.amount,
    this.provider,
    this.paymentType,
    this.status,
    this.transactionReference,
    this.providerTransactionId,
    this.providerResponse,
    this.paidAt,
    this.createdAt,
    this.updatedAt,
  });

  String formatPrice(double value) {
    final s = value.round().toString();
    final buf = StringBuffer();
    for (int i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) buf.write(' ');
      buf.write(s[i]);
    }
    return '${buf.toString()} FCFA';
  }

  String get amountLabel => formatPrice(amount);

  String? get providerLabel {
    switch (provider) {
      case 'ORANGE_MONEY':
        return 'Orange Money';
      case 'MTN_MONEY':
        return 'MTN Money';
      case 'WAVE':
        return 'Wave';
      case 'DJAMO':
        return 'Djamo';
      case 'BANK_TRANSFER':
        return 'Virement bancaire';
      case 'CARD':
        return 'Carte bancaire';
      case 'CASH':
        return 'Espèces';
      case 'MANUAL':
        return 'Paiement manuel';
      case 'PROMO_CREDIT':
        return 'Crédit promo';
      default:
        return provider;
    }
  }

  String? get paymentTypeLabel {
    switch (paymentType) {
      case 'DEPOSIT':
        return 'Acompte';
      case 'FINAL_PAYMENT':
        return 'Solde';
      case 'REFUND':
        return 'Remboursement';
      case 'SOUBSCRIPTION':
        return 'Abonnement';
      default:
        return paymentType;
    }
  }

  String? get statusLabel {
    switch (status) {
      case 'SUCCESS':
        return 'Succès';
      case 'PENDING':
        return 'En attente';
      case 'FAILED':
        return 'Échec';
      case 'CANCELLED':
        return 'Annulé';
      default:
        return status;
    }
  }
}
