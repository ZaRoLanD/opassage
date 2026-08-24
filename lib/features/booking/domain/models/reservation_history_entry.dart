class ReservationHistoryEntry {
  final String id;
  final String? oldStatus;
  final String newStatus;
  final String? changedBy;
  final String? comment;
  final DateTime createdAt;

  const ReservationHistoryEntry({
    required this.id,
    required this.oldStatus,
    required this.newStatus,
    required this.changedBy,
    required this.comment,
    required this.createdAt,
  });

  String get transitionLabel {
    final oldLabel = oldStatus == null ? null : statusLabel(oldStatus!);
    final newLabel = statusLabel(newStatus);
    if (oldLabel == null || oldLabel.isEmpty) return newLabel;
    return '$oldLabel -> $newLabel';
  }

  static String statusLabel(String status) {
    switch (status) {
      case 'PENDING':
        return 'En attente';
      case 'APPROVED':
        return 'Approuvée';
      case 'CONFIRMED':
        return 'Confirmée';
      case 'CHECKED_IN':
        return 'Séjour commencé';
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
}
