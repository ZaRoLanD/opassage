import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:opassage/core/theme/app_theme.dart';
import 'package:opassage/features/hote/domain/models/host_models.dart';
import 'package:opassage/features/hote/presentation/providers/hote_providers.dart';
import 'package:opassage/features/hote/presentation/utils/hote_error_message.dart';
import 'package:opassage/features/hote/presentation/utils/reservation_format.dart';

final _qrDateFormat = DateFormat('dd/MM/yyyy à HH:mm', 'fr_FR');
final _qrMoneyFormat = NumberFormat('#,##0', 'fr_FR');

String _checkInDurationLabel(QrCheckInPreview preview) {
  final start = preview.checkInAt;
  final end = preview.checkOutAt;
  if (preview.pricingType == 'SHORT_STAY' ||
      preview.pricingType == 'LONG_STAY') {
    final startDate = DateTime.utc(start.year, start.month, start.day);
    final endDate = DateTime.utc(end.year, end.month, end.day);
    final nights = endDate.difference(startDate).inDays;
    return '$nights nuit${nights > 1 ? 's' : ''}';
  }
  final minutes = end.difference(start).inMinutes;
  if (minutes <= 0) return '—';
  final hours = minutes ~/ 60;
  final rest = minutes % 60;
  if (rest == 0) return '$hours h';
  return hours == 0 ? '$rest min' : '$hours h $rest min';
}

/// Scanner du QR code presente par le client a son arrivee :
/// valide le check-in cote backend et affiche le resultat.
class QrScannerPage extends ConsumerStatefulWidget {
  const QrScannerPage({super.key});

  @override
  ConsumerState<QrScannerPage> createState() => _QrScannerPageState();
}

class _QrScannerPageState extends ConsumerState<QrScannerPage>
    with WidgetsBindingObserver {
  static const _scanStabilizationDelay = Duration(milliseconds: 900);

  final MobileScannerController _controller = MobileScannerController(
    autoStart: false,
    formats: const [BarcodeFormat.qrCode],
  );
  Future<void> _cameraQueue = Future<void>.value();
  bool _processing = false;
  bool _retrying = false;
  bool _disposing = false;
  bool _torchEnabled = false;
  String? _cameraError;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _controller.addListener(_cameraChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_startCamera());
    });
  }

  void _cameraChanged() {
    if (!mounted) return;
    final error = _controller.value.error;
    final torchEnabled = _controller.value.torchState == TorchState.on;
    final cameraError = error == null ? null : _cameraErrorMessage(error);
    if (_torchEnabled == torchEnabled && _cameraError == cameraError) return;
    setState(() {
      _torchEnabled = torchEnabled;
      _cameraError = cameraError;
    });
  }

  String _cameraErrorMessage(MobileScannerException error) {
    return switch (error.errorCode) {
      MobileScannerErrorCode.permissionDenied =>
        "Autorise l'accès à la caméra dans les paramètres du téléphone, puis réessaie.",
      MobileScannerErrorCode.unsupported =>
        "La caméra de ce téléphone n'est pas compatible avec le scanner.",
      _ =>
        "Impossible de démarrer la caméra. Ferme les autres applications qui l'utilisent, puis réessaie.",
    };
  }

  Future<void> _enqueueCameraOperation(
    Future<void> Function() operation,
  ) {
    final next = _cameraQueue.then((_) => operation());
    _cameraQueue = next.then<void>(
      (_) {},
      onError: (Object _, StackTrace __) {},
    );
    return next;
  }

  Future<void> _startCamera() {
    return _enqueueCameraOperation(() async {
      if (!mounted ||
          _disposing ||
          _processing ||
          _controller.value.isRunning ||
          WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) {
        return;
      }
      try {
        await _controller.start();
        if (mounted && _cameraError != null) {
          setState(() => _cameraError = null);
        }
      } on MobileScannerException catch (error) {
        if (mounted) {
          setState(() => _cameraError = _cameraErrorMessage(error));
        }
      } catch (_) {
        if (mounted) {
          setState(() => _cameraError =
              'Caméra indisponible. Réessaie dans quelques instants.');
        }
      }
    });
  }

  Future<void> _stopCamera() {
    return _enqueueCameraOperation(() async {
      try {
        await _controller.stop();
      } catch (_) {
        // The camera may already be released during a lifecycle transition.
      }
    });
  }

  Future<void> _retryCamera() async {
    if (_retrying || _processing || _disposing) return;
    setState(() => _retrying = true);
    try {
      await _enqueueCameraOperation(() async {
        try {
          await _controller.stop();
        } catch (_) {
          // A failed initialization can leave the native camera half-stopped.
        }
        await Future<void>.delayed(const Duration(milliseconds: 350));
        if (!mounted ||
            _disposing ||
            WidgetsBinding.instance.lifecycleState !=
                AppLifecycleState.resumed) {
          return;
        }
        await _controller.start();
        if (mounted) setState(() => _cameraError = null);
      });
    } on MobileScannerException catch (error) {
      if (mounted) setState(() => _cameraError = _cameraErrorMessage(error));
    } catch (_) {
      if (mounted) {
        setState(() => _cameraError =
            'Caméra indisponible. Réessaie dans quelques instants.');
      }
    } finally {
      if (mounted) setState(() => _retrying = false);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_startCamera());
    } else {
      unawaited(_stopCamera());
    }
  }

  @override
  void dispose() {
    _disposing = true;
    WidgetsBinding.instance.removeObserver(this);
    _controller.removeListener(_cameraChanged);
    _cameraQueue = _cameraQueue.then((_) async {
      try {
        await _controller.stop();
      } finally {
        await _controller.dispose();
      }
    });
    unawaited(_cameraQueue);
    super.dispose();
  }

  Future<void> _onDetect(BarcodeCapture capture) async {
    if (_processing) return;
    final raw =
        capture.barcodes.isEmpty ? null : capture.barcodes.first.rawValue;
    if (raw == null || raw.isEmpty) return;

    setState(() => _processing = true);
    await _stopCamera();
    if (!mounted) return;

    final token = raw.contains('/') ? raw.split('/').last : raw;

    try {
      await Future<void>.delayed(_scanStabilizationDelay);
      if (!mounted) return;

      final preview = await ref.read(hoteRepositoryProvider).previewQr(token);
      if (!mounted) return;

      final confirmed = await _showCheckInConfirmation(preview);
      if (!mounted || !confirmed) return;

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
    } finally {
      if (mounted) {
        setState(() => _processing = false);
        await _startCamera();
      }
    }
  }

  Future<bool> _showCheckInConfirmation(QrCheckInPreview preview) async {
    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        icon: const Icon(
          Icons.fact_check_outlined,
          color: AppColors.primary,
          size: 44,
        ),
        title: const Text(
          'Vérifier avant le check-in',
          textAlign: TextAlign.center,
        ),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  preview.reservationNumber,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 12),
                Center(
                  child: CircleAvatar(
                    radius: 38,
                    backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                    foregroundImage:
                        preview.opasseurPhotoUrl?.isNotEmpty == true
                            ? NetworkImage(preview.opasseurPhotoUrl!)
                            : null,
                    child: const Icon(
                      Icons.person_outline,
                      color: AppColors.primary,
                      size: 38,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                _CheckInDetailRow(
                  label: 'Pseudo',
                  value: preview.opasseurPseudonym?.isNotEmpty == true
                      ? preview.opasseurPseudonym!
                      : preview.opasseurName,
                ),
                _CheckInDetailRow(
                  label: 'Type de client',
                  value: preview.premiumClient == null
                      ? '—'
                      : preview.premiumClient!
                          ? 'Premium'
                          : 'Classic',
                ),
                if (preview.opasseurPhone?.isNotEmpty == true)
                  _CheckInDetailRow(
                    label: 'Téléphone',
                    value: preview.opasseurPhone!,
                  ),
                _CheckInDetailRow(
                  label: 'Établissement',
                  value: preview.establishmentName,
                ),
                _CheckInDetailRow(label: 'Espace', value: preview.roomName),
                _CheckInDetailRow(
                  label: 'Catégorie de commande',
                  value: pricingLabels[preview.pricingType] ?? '—',
                ),
                _CheckInDetailRow(
                  label: 'Type de réservation',
                  value: switch (preview.reservationType) {
                    'EXPRESS' => 'Express',
                    'CLASSIC' => 'Classic',
                    _ => '—',
                  },
                ),
                _CheckInDetailRow(
                  label: 'Période',
                  value:
                      '${_qrDateFormat.format(preview.checkInAt.toLocal())}\n'
                      '→ ${_qrDateFormat.format(preview.checkOutAt.toLocal())}',
                ),
                _CheckInDetailRow(
                  label: 'Durée',
                  value: _checkInDurationLabel(preview),
                ),
                _CheckInDetailRow(
                  label: 'Total',
                  value: '${_qrMoneyFormat.format(preview.totalAmount)} FCFA',
                ),
                _CheckInDetailRow(
                  label: 'Voyageurs',
                  value: preview.guestCount.toString(),
                ),
                _CheckInDetailRow(
                  label: 'Déjà payé',
                  value: '${_qrMoneyFormat.format(preview.paidAmount)} FCFA',
                ),
                _CheckInDetailRow(
                  label: 'Reste à payer',
                  value:
                      '${_qrMoneyFormat.format(preview.remainingAmount)} FCFA',
                  valueColor: preview.remainingAmount > 0
                      ? Colors.deepOrange
                      : const Color(0xFF1B9E77),
                ),
                if (preview.specialRequests?.trim().isNotEmpty == true) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Demande du client : ${preview.specialRequests}',
                    style: const TextStyle(fontStyle: FontStyle.italic),
                  ),
                ],
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFEBEE),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFE90B2F)),
                  ),
                  child: const Text(
                    '⛔⛔⛔\n'
                    'Valider le check-in suppose que vous confirmez avoir '
                    'visuellement vérifié le client, les détails de la '
                    'commande affichés et encaissé le « reste à payer ».',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Color(0xFFB00020),
                      fontWeight: FontWeight.w900,
                      height: 1.35,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primary,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Valider le check-in'),
          ),
        ],
      ),
    );
    return confirmed ?? false;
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
            tapToFocus: true,
            errorBuilder: (context, error) => const SizedBox.expand(),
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
                    if (!_controller.value.isRunning ||
                        _controller.value.torchState ==
                            TorchState.unavailable) {
                      return;
                    }
                    try {
                      await _controller.toggleTorch();
                    } catch (_) {
                      if (mounted) {
                        setState(() => _cameraError =
                            'Lampe indisponible sur cet appareil.');
                      }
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
                _cameraError ??
                    (_processing
                        ? 'Code détecté, préparation de la vérification...'
                        : "Scanne le code QR pour encaisser et recevoir l'OPasseur"),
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
            left: 24,
            right: 24,
            bottom: padding.bottom + 44,
            child: ElevatedButton(
              onPressed: _processing || _retrying
                  ? null
                  : _cameraError != null
                      ? _retryCamera
                      : _startCamera,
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
              child: Text(_processing
                  ? 'Scan en cours'
                  : _retrying
                      ? 'Redémarrage...'
                      : _cameraError != null
                          ? 'Réessayer'
                          : 'Scanne un code'),
            ),
          ),
        ],
      ),
    );
  }
}

class _CheckInDetailRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;

  const _CheckInDetailRow({
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 108,
            child: Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(
                color: valueColor,
                fontWeight: FontWeight.w800,
              ),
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
