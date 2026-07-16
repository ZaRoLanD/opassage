import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:opassage/core/theme/app_theme.dart';
import 'package:opassage/features/hote/presentation/providers/hote_providers.dart';
import 'package:opassage/features/hote/presentation/utils/hote_error_message.dart';

/// Scanner du QR code presente par le client a son arrivee :
/// valide le check-in cote backend et affiche le resultat.
class QrScannerPage extends ConsumerStatefulWidget {
  const QrScannerPage({super.key});

  @override
  ConsumerState<QrScannerPage> createState() => _QrScannerPageState();
}

class _QrScannerPageState extends ConsumerState<QrScannerPage> {
  final MobileScannerController _controller = MobileScannerController();
  bool _processing = false;
  bool _torchEnabled = false;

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

    final token = raw.contains('/') ? raw.split('/').last : raw;

    try {
      final reservationNumber =
          await ref.read(hoteRepositoryProvider).scanQr(token);
      ref.invalidate(hoteReservationsProvider);
      ref.invalidate(hoteReservationsPagerProvider);
      ref.invalidate(hoteStatsProvider);
      ref.invalidate(hoteDashboardProvider);
      if (!mounted) return;
      await _showResult(
        success: true,
        title: 'Check-in confirme',
        message:
            'Reservation $reservationNumber - le sejour du client demarre.',
      );
    } catch (e) {
      if (!mounted) return;
      await _showResult(
        success: false,
        title: 'QR refuse',
        message: hoteFriendlyError(e, fallback: 'QR code invalide ou expire'),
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
              backgroundColor: success ? AppColors.primary : Colors.redAccent,
            ),
            onPressed: () => Navigator.pop(ctx),
            child: Text(success ? 'Parfait' : 'Reessayer'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final padding = MediaQuery.paddingOf(context);
    final screen = MediaQuery.sizeOf(context);

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        alignment: Alignment.center,
        children: [
          MobileScanner(
            controller: _controller,
            onDetect: _onDetect,
          ),
          Container(color: Colors.black.withValues(alpha: 0.38)),
          Positioned(
            top: padding.top + 34,
            left: 28,
            right: 28,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _ScannerIconButton(
                  tooltip: 'Fermer',
                  icon: Icons.close,
                  onPressed: () => Navigator.pop(context),
                ),
                _ScannerIconButton(
                  tooltip: _torchEnabled
                      ? 'Desactiver la lampe'
                      : 'Activer la lampe',
                  icon: _torchEnabled
                      ? Icons.flashlight_on_outlined
                      : Icons.flashlight_off_outlined,
                  onPressed: () async {
                    await _controller.toggleTorch();
                    if (mounted) {
                      setState(() => _torchEnabled = !_torchEnabled);
                    }
                  },
                ),
              ],
            ),
          ),
          const _ScannerFrame(),
          Positioned(
            top: screen.height * 0.67,
            left: 24,
            right: 24,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.42),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                _processing
                    ? 'Verification du code QR...'
                    : "Scanne le code QR pour encaisser et recevoir l'OPasseur",
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.accent,
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ),
          Positioned(
            left: 92,
            right: 92,
            bottom: padding.bottom + 44,
            child: ElevatedButton(
              onPressed: _processing ? null : () {},
              style: ElevatedButton.styleFrom(
                minimumSize: const Size.fromHeight(54),
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.accent,
                disabledBackgroundColor:
                    AppColors.primary.withValues(alpha: 0.7),
                disabledForegroundColor:
                    AppColors.accent.withValues(alpha: 0.8),
                elevation: 8,
                shadowColor: Colors.black,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(28),
                  side: const BorderSide(color: Colors.black, width: 2.2),
                ),
                textStyle: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                ),
              ),
              child: Text(_processing ? 'Scan en cours' : 'Scanne un code'),
            ),
          ),
        ],
      ),
    );
  }
}

class _ScannerIconButton extends StatelessWidget {
  final String tooltip;
  final IconData icon;
  final VoidCallback onPressed;

  const _ScannerIconButton({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      icon: Icon(icon, size: 42),
      color: Colors.white,
      style: IconButton.styleFrom(
        backgroundColor: Colors.black.withValues(alpha: 0.08),
      ),
    );
  }
}

class _ScannerFrame extends StatelessWidget {
  const _ScannerFrame();

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final width = size.width * 0.76;
    final height = width * 0.88;

    return CustomPaint(
      size: Size(width, height),
      painter: const _ScannerFramePainter(),
    );
  }
}

class _ScannerFramePainter extends CustomPainter {
  const _ScannerFramePainter();

  static const double _purpleWidth = 22;
  static const double _yellowWidth = 3.2;
  static const double _radius = 46;

  @override
  void paint(Canvas canvas, Size size) {
    final outer = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(_radius),
    );
    final innerRect = Rect.fromLTWH(
      _purpleWidth,
      _purpleWidth,
      size.width - (_purpleWidth * 2),
      size.height - (_purpleWidth * 2),
    );
    final inner = RRect.fromRectAndRadius(
      innerRect,
      const Radius.circular(_radius - _purpleWidth),
    );

    final framePath = Path()
      ..addRRect(outer)
      ..addRRect(inner)
      ..fillType = PathFillType.evenOdd;

    canvas.drawPath(
      framePath,
      Paint()
        ..color = AppColors.primary
        ..style = PaintingStyle.fill,
    );

    canvas.drawRRect(
      inner,
      Paint()
        ..color = AppColors.accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = _yellowWidth,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
