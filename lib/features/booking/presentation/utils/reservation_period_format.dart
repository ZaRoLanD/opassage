import 'package:intl/intl.dart';
import 'package:opassage/features/booking/domain/models/reservation.dart';

String reservationDateTimeLabel(DateTime value) {
  return DateFormat("d MMM yyyy 'à' HH'h'mm", 'fr_FR').format(value);
}

String reservationDurationLabel(Reservation reservation) {
  final start = reservation.checkInAt;
  final end = reservation.checkOutAt;
  final pricingType = reservation.pricingType.toUpperCase();
  final isStay = pricingType == 'SHORT_STAY' || pricingType == 'LONG_STAY';

  if (isStay) {
    final startDate = DateTime.utc(start.year, start.month, start.day);
    final endDate = DateTime.utc(end.year, end.month, end.day);
    final calendarNights = endDate.difference(startDate).inDays;
    final nights = calendarNights > 0
        ? calendarNights
        : reservation.durationValue.clamp(1, 365);
    return '$nights nuitée${nights > 1 ? 's' : ''}';
  }

  final totalMinutes = end.difference(start).inMinutes;
  if (totalMinutes <= 0) return 'Durée non disponible';
  if (totalMinutes < 60) return '$totalMinutes min';

  final hours = totalMinutes ~/ 60;
  final minutes = totalMinutes % 60;
  if (minutes == 0) return '$hours h';
  return '$hours h ${minutes.toString().padLeft(2, '0')} min';
}

String reservationCompactPeriodLabel(Reservation reservation) {
  final dateFormat = DateFormat('d MMM', 'fr_FR');
  final timeFormat = DateFormat("HH'h'mm", 'fr_FR');
  final start = dateFormat.format(reservation.checkInAt);
  final end = dateFormat.format(reservation.checkOutAt);
  final isSameDay = reservation.checkInAt.year == reservation.checkOutAt.year &&
      reservation.checkInAt.month == reservation.checkOutAt.month &&
      reservation.checkInAt.day == reservation.checkOutAt.day;
  if (isSameDay) {
    return '$start · ${timeFormat.format(reservation.checkInAt)} → '
        '${timeFormat.format(reservation.checkOutAt)} · '
        '${reservationDurationLabel(reservation)}';
  }
  return '$start → $end · ${reservationDurationLabel(reservation)}';
}
