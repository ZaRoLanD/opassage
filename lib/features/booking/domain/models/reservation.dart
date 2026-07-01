/// ModÃ¨le domaine - rÃ©sultat d'une rÃ©servation.
class Reservation {
  final String id;
  final String reservationNumber;
  final String roomId;
  final String roomName;
  final String? establishmentName;
  final String? establishmentCity;
  final String pricingType;
  final int durationValue;
  final DateTime checkInAt;
  final DateTime checkOutAt;
  final int guestCount;
  final String? specialRequests;
  final double totalAmount;
  final double depositAmount;
  final double remainingAmount;
  final String status;
  final String? qrCodeToken;
  final DateTime? qrCodeExpiresAt;
  final bool? qrCodeUsed;
  final DateTime createdAt;

  const Reservation({
    required this.id,
    required this.reservationNumber,
    required this.roomId,
    required this.roomName,
    this.establishmentName,
    this.establishmentCity,
    required this.pricingType,
    required this.durationValue,
    required this.checkInAt,
    required this.checkOutAt,
    required this.guestCount,
    this.specialRequests,
    required this.totalAmount,
    required this.depositAmount,
    required this.remainingAmount,
    required this.status,
    this.qrCodeToken,
    this.qrCodeExpiresAt,
    this.qrCodeUsed,
    required this.createdAt,
  });

  bool get hasActiveQrCode =>
      status == 'CONFIRMED' &&
      qrCodeToken != null &&
      qrCodeToken!.isNotEmpty &&
      qrCodeUsed != true;

  String get statusLabel {
    switch (status) {
      case 'PENDING':
        return 'En attente';
      case 'APPROVED':
        return 'ApprouvÃ©e';
      case 'CONFIRMED':
        return 'ConfirmÃ©e';
      case 'CHECKED_IN':
        return 'En cours';
      case 'COMPLETED':
        return 'TerminÃ©e';
      case 'CANCELLED':
        return 'AnnulÃ©e';
      case 'REFUNDED':
        return 'RemboursÃ©e';
      case 'REJECTED':
        return 'RefusÃ©e';
      case 'EXPIRED':
        return 'ExpirÃ©e';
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

  String get totalLabel => formatPrice(totalAmount);
  String get depositLabel => formatPrice(depositAmount);
}
