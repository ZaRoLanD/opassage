import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:opassage/core/theme/app_theme.dart';
import 'package:opassage/features/hote/presentation/providers/hote_providers.dart';

/// Scanner du QR code présenté par le client à son arrivée :
/// valide le check-in côté backend et affiche le résultat.
class QrScannerPage extends ConsumerStatefulWidget {
  const QrScannerPage({super.key});

  @override
  ConsumerState<QrScannerPage> createState() => _QrScannerPageState();
}

class _QrScannerPageState extends ConsumerState<QrScannerPage> {
  final MobileScannerController _controller = MobileScannerController();
  bool _processing = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _onDetect(BarcodeCapture capture) async {
    if (_processing) return;
    final raw =
        capture.barcodes.isEmpty ? null : capture.barcodes.first.rawValue;
    if (raw == null || raw.isEmpty) return;

    setState(() => _processing = true);
    await _controller.stop();

    // Le QR encode le token de check-in (éventuellement sous forme
    // d'URL — on ne garde que le dernier segment dans ce cas).
    final token = raw.contains('/') ? raw.split('/').last : raw;

    try {
      final reservationNumber =
          await ref.read(hoteRepositoryProvider).scanQr(token);
      ref.invalidate(hoteReservationsProvider);
      ref.invalidate(hoteStatsProvider);
      if (!mounted) return;
      await _showResult(
        success: true,
        title: 'Check-in confirmé',
        message:
            'Réservation $reservationNumber — le séjour du client démarre.',
      );
    } catch (e) {
      if (!mounted) return;
      await _showResult(
        success: false,
        title: 'QR refusé',
        message: e.toString().replaceFirst('Exception: ', ''),
      );
    }

    if (!mounted) return;
    setState(() => _processing = false);
    await _controller.start();
  }

  Future<void> _showResult({
    required bool success,
    required String title,
    required String message,
  }) {
    return showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: Icon(
          success ? Icons.check_circle : Icons.error,
          color: success ? const Color(0xFF1B9E77) : Colors.redAccent,
          size: 48,
        ),
        title: Text(title),
        content: Text(message, textAlign: TextAlign.center),
        actions: [
          FilledButton(
            style: FilledButton.styleFrom(
                backgroundColor:
                    success ? AppColors.primary : Colors.redAccent),
            onPressed: () => Navigator.pop(ctx),
            child: Text(success ? 'Parfait' : 'Réessayer'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.white,
        title: const Text('Scanner un QR code'),
        actions: [
          IconButton(
            onPressed: () => _controller.toggleTorch(),
            icon: const Icon(Icons.flashlight_on_outlined),
          ),
        ],
      ),
      body: Stack(
        alignment: Alignment.center,
        children: [
          MobileScanner(
            controller: _controller,
            onDetect: _onDetect,
          ),
          // Cadre de visée
          Container(
            width: 250,
            height: 250,
            decoration: BoxDecoration(
              border: Border.all(color: AppColors.accent, width: 3),
              borderRadius: BorderRadius.circular(20),
            ),
          ),
          Positioned(
            bottom: 40,
            left: 24,
            right: 24,
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.6),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                _processing
                    ? 'Vérification en cours…'
                    : 'Demande au client de présenter le QR code de sa réservation.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.white, fontSize: 14),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
