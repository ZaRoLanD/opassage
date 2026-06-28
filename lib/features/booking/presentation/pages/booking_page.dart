import 'package:flutter/material.dart';
import 'package:opassage/core/theme/app_theme.dart';
import 'package:opassage/features/room/domain/models/room_detail.dart';

/// Page de réservation — à implémenter.
class BookingPage extends StatelessWidget {
  final RoomDetail room;

  const BookingPage({super.key, required this.room});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        leading: BackButton(
          color: AppColors.white,
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text(
          'Réservation',
          style: TextStyle(
            color: AppColors.accent,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.calendar_month,
                  size: 64, color: AppColors.primary),
              const SizedBox(height: 16),
              Text(
                room.establishmentName ?? room.name,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              const Text(
                'La page de réservation est en cours de développement.',
                style: TextStyle(
                  fontSize: 14,
                  color: AppColors.textSecondary,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
