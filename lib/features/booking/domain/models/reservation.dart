/// Modèle domaine - résultat d'une réservation.
class Reservation {
  final String id;
  final String reservationNumber;
  final String roomId;
  final String roomName;
  final String? establishmentName;
  final String? establishmentCity;
  final double? establishmentLatitude;
  final double? establishmentLongitude;
  final String? hostPhoneNumber;
  final String pricingType;
  final int durationValue;
  final DateTime checkInAt;
  final DateTime checkOutAt;
  final DateTime? cancellationDeadlineAt;
  final int guestCount;
  final String? specialRequests;
  final double totalAmount;
  final double depositAmount;
  final double paidAmount;
  final double remainingAmount;
  final String status;
  final String? hostComment;
  final String? paymentProvider;
  final String? paymentType;
  final String? paymentStatus;
  final double? paymentAmount;
  final String? paymentReference;
  final String? transactionReference;
  final String? providerTransactionId;
  final DateTime? paidAt;
  final String? qrCodeToken;
  final DateTime? qrCodeExpiresAt;
  final bool? qrCodeUsed;
  final DateTime? approvedAt;
  final DateTime? expiresAt;
  final int? paymentDisplayRemainingSeconds;
  final DateTime? paymentDisplayDeadline;
  final DateTime createdAt;

  const Reservation({
    required this.id,
    required this.reservationNumber,
    required this.roomId,
    required this.roomName,
    this.establishmentName,
    this.establishmentCity,
    this.establishmentLatitude,
    this.establishmentLongitude,
    this.hostPhoneNumber,
    required this.pricingType,
    required this.durationValue,
    required this.checkInAt,
    required this.checkOutAt,
    this.cancellationDeadlineAt,
    required this.guestCount,
    this.specialRequests,
    required this.totalAmount,
    required this.depositAmount,
    this.paidAmount = 0,
    required this.remainingAmount,
    required this.status,
    this.hostComment,
    this.paymentProvider,
    this.paymentType,
    this.paymentStatus,
    this.paymentAmount,
    this.paymentReference,
    this.transactionReference,
    this.providerTransactionId,
    this.paidAt,
    this.qrCodeToken,
    this.qrCodeExpiresAt,
    this.qrCodeUsed,
    this.approvedAt,
    this.expiresAt,
    this.paymentDisplayRemainingSeconds,
    this.paymentDisplayDeadline,
    required this.createdAt,
  });

  bool get hasActiveQrCode =>
      status == 'CONFIRMED' &&
      qrCodeToken != null &&
      qrCodeToken!.isNotEmpty &&
      qrCodeUsed != true;

  bool get canRequestRefund {
    if (status != 'CONFIRMED') return false;
    final deadline = cancellationDeadlineAt;
    return deadline != null && !DateTime.now().isAfter(deadline);
  }

  String get statusLabel {
    switch (status) {
      case 'PENDING':
        return 'En attente';
      case 'APPROVED':
        return 'Approuvée';
      case 'CONFIRMED':
        return 'Confirmée';
      case 'CHECKED_IN':
        return 'En cours';
      case 'COMPLETED':
        return 'Terminée';
      case 'CANCELLED':
        return 'Annulée';
      case 'REFUNDED':
        return 'Remboursée';
      case 'REJECTED':
        return 'Refusée';
      case 'EXPIRED':
        return 'Annulée automatiquement';
      default:
        return status;
    }
  }

  String formatPrice(double amount) {
    final s = amount.round().toString();
    final buf = StringBuffer();
    for (int i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) buf.write(' ');
      buf.write(s[i]);
    }
    return '${buf.toString()} FCFA';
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

  String? get paymentStatusLabel {
    switch (paymentStatus) {
      case 'SUCCESS':
        return 'Succès';
      case 'PENDING':
        return 'En attente';
      case 'FAILED':
        return 'Échec';
      case 'CANCELLED':
        return 'Annulé';
      default:
        return paymentStatus;
    }
  }

  /// Message d'explication pour une réservation refusée — priorise
  /// le motif saisi par l'hôte, sinon un message générique orientant
  /// vers une nouvelle recherche (cas fréquent : chambre indisponible).
  String get rejectionMessage {
    final comment = hostComment?.trim();
    if (comment != null && comment.isNotEmpty) return comment;
    return 'Cette chambre n\'est plus disponible pour ces dates. '
        'Cherche un autre établissement.';
  }

  double get onSiteRemainingAmount {
    final remaining = totalAmount - confirmedDepositAmount;
    return remaining > 0 ? remaining : 0;
  }

  String get onSiteRemainingLabel => formatPrice(onSiteRemainingAmount);

  String? get paymentProviderLabel {
    switch (paymentProvider) {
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
        return paymentProvider;
    }
  }

  String get totalLabel => formatPrice(totalAmount);
  String get depositLabel => formatPrice(depositAmount);
  double get confirmedDepositAmount {
    final amount = paymentAmount;
    if (amount != null && amount > 0) return amount;
    if (depositAmount > 0) return depositAmount;
    return paidAmount;
  }

  String get confirmedDepositLabel => formatPrice(confirmedDepositAmount);
  String get paidLabel => formatPrice(paidAmount);
  String get remainingLabel => formatPrice(remainingAmount);
  bool get isFullyPaid => paidAmount >= totalAmount;
}
