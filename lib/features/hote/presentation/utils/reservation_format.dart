import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:opassage/core/theme/app_theme.dart';
import 'package:opassage/features/hote/domain/models/host_models.dart';

final fcfaFormat = NumberFormat('#,##0', 'fr_FR');
final shortDateFormat = DateFormat('d MMM', 'fr_FR');
final longDateFormat = DateFormat("'Le' d MMM yyyy", 'fr_FR');
final compactDateFormat = DateFormat('dd/MM/yyyy');
final timeFormat = DateFormat("HH'h'mm", 'fr_FR');

const statusLabels = <String, String>{
  'PENDING': 'En attente',
  'APPROVED': 'Approuvée',
  'CONFIRMED': 'Confirmée',
  'CHECKED_IN': 'En cours',
  'COMPLETED': 'Terminée',
  'CANCELLED': 'Annulée',
  'REFUNDED': 'Remboursée',
  'REJECTED': 'Rejetée',
  'EXPIRED': 'Expirée automatiquement',
};

const pricingLabels = <String, String>{
  'REPOS': 'Repos / Dayuse',
  'HALF_DAY': 'Demi-journée',
  'SHORT_STAY': 'Court séjour',
  'LONG_STAY': 'Long séjour',
};

const establishmentTypeLabels = <String, String>{
  'HOTEL': 'Hôtel',
  'RESIDENCE_MEUBLEE': 'Résidence meublée',
};

/// Couleur du badge de statut (maquette).
Color statusColor(String status) => switch (status) {
      'PENDING' => AppColors.accentDark,
      'APPROVED' || 'CONFIRMED' => const Color(0xFF1B9E77),
      'CHECKED_IN' => AppColors.primary,
      'COMPLETED' => AppColors.grey,
      _ => Colors.redAccent,
    };

/// Durée lisible : nuits pour un séjour, heures pour un repos.
String durationLabel(HostReservation r) {
  final start = r.checkInAt;
  final end = r.checkOutAt;
  if (start == null || end == null) return '';

  final diff = end.difference(start);
  final pricingType = r.pricingType?.toUpperCase();
  final isStay = pricingType == 'SHORT_STAY' || pricingType == 'LONG_STAY';

  if (isStay) {
    final startDate = DateTime.utc(start.year, start.month, start.day);
    final endDate = DateTime.utc(end.year, end.month, end.day);
    final calendarNights = endDate.difference(startDate).inDays;
    final nights = calendarNights < 1 ? 1 : calendarNights;
    return '($nights nuitée${nights > 1 ? 's' : ''})';
  }

  if (diff.inHours < 24) return '(${diff.inHours} h)';
  final days = diff.inDays;
  return '($days jour${days > 1 ? 's' : ''})';
}

/// « De {date+heure} → {date+heure} (durée) », ou '—' si dates absentes.
String periodLabel(HostReservation r) {
  if (r.checkInAt == null || r.checkOutAt == null) return '—';
  return '${shortDateFormat.format(r.checkInAt!)} ${timeFormat.format(r.checkInAt!)}'
      ' → ${shortDateFormat.format(r.checkOutAt!)} ${timeFormat.format(r.checkOutAt!)} ${durationLabel(r)}';
}

/// « Émis il y a X » de la maquette.
String emittedAgo(DateTime? createdAt) {
  if (createdAt == null) return '';
  final diff = DateTime.now().difference(createdAt);
  if (diff.inMinutes < 1) return "Émis à l'instant";
  if (diff.inMinutes < 60) return 'Émis il y a ${diff.inMinutes} min';
  if (diff.inHours < 24) return 'Émis il y a ${diff.inHours} h';
  if (diff.inDays == 1) return 'Émis hier';
  return 'Émis il y a ${diff.inDays} jours';
}
