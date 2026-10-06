import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:opassage/core/router/app_router.dart';
import 'package:opassage/core/theme/app_theme.dart';
import 'package:opassage/core/widgets/payment_provider_logo.dart';
import 'package:opassage/features/booking/domain/models/arrival_confirmation.dart';
import 'package:opassage/features/booking/presentation/providers/booking_notifier.dart';
import 'package:opassage/features/profile/premium_subscriptions_provider.dart';
import 'package:url_launcher/url_launcher.dart';

class FinalPaymentPage extends ConsumerStatefulWidget {
  final ArrivalConfirmation confirmation;

  const FinalPaymentPage({
    super.key,
    required this.confirmation,
  });

  @override
  ConsumerState<FinalPaymentPage> createState() => _FinalPaymentPageState();
}

class _FinalPaymentPageState extends ConsumerState<FinalPaymentPage> {
  Timer? _ticker;
  Timer? _statusPoller;
  String _provider = 'WAVE';
  bool _paying = false;
  bool _paymentStarted = false;
  String? _error;

  int get _remainingSeconds {
    final seconds =
        widget.confirmation.localDeadline.difference(DateTime.now()).inSeconds +
            1;
    return seconds.clamp(0, 300).toInt();
  }

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {});
      if (_remainingSeconds == 0 && !_paymentStarted) _finish();
    });
  }

  Future<void> _pay() async {
    if (_paying || _remainingSeconds == 0) return;
    setState(() {
      _paying = true;
      _error = null;
    });
    try {
      final initiation =
          await ref.read(reservationRepositoryProvider).processFinalPayment(
                reservationId: widget.confirmation.reservationId,
                provider: _provider,
              );
      final url = initiation.paymentUrl;
      if (url == null || url.isEmpty) {
        throw Exception('Lien de paiement indisponible');
      }
      final opened = await launchUrl(
        Uri.parse(url),
        mode: LaunchMode.externalApplication,
      );
      if (!opened) throw Exception('Impossible d’ouvrir le paiement');
      if (!mounted) return;
      setState(() => _paymentStarted = true);
      _statusPoller ??= Timer.periodic(
        const Duration(seconds: 3),
        (_) => _checkCompletion(),
      );
    } catch (error) {
      if (mounted) {
        setState(
            () => _error = error.toString().replaceFirst('Exception: ', ''));
      }
    } finally {
      if (mounted) setState(() => _paying = false);
    }
  }

  Future<void> _checkCompletion() async {
    try {
      final pending = await ref
          .read(reservationRepositoryProvider)
          .getPendingArrivalConfirmation();
      if (pending == null && mounted) _finish();
    } catch (_) {
      // Le prochain passage réessaiera tant que l'échéance court.
    }
  }

  void _finish() {
    if (!mounted) return;
    _ticker?.cancel();
    _statusPoller?.cancel();
    context.go(AppRoutes.orders);
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _statusPoller?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isPremium = ref.watch(isOpasseurPremiumProvider);
    final minutes = _remainingSeconds ~/ 60;
    final seconds = (_remainingSeconds % 60).toString().padLeft(2, '0');
    final amount = NumberFormat.currency(
      locale: 'fr_FR',
      symbol: 'FCFA',
      decimalDigits: 0,
    ).format(widget.confirmation.amountToPay);

    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: const Color(0xFFF8F7FC),
        appBar: AppBar(
          backgroundColor: isPremium ? AppColors.accent : null,
          foregroundColor: isPremium ? AppColors.primary : null,
          automaticallyImplyLeading: false,
          title: const Text('Confirmation de venue'),
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: const Color(0xFFE90B2F),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.timer_outlined,
                        color: Colors.white, size: 32),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(
                        _paymentStarted
                            ? 'Paiement en cours de vérification'
                            : 'Finalise le paiement avant la fin du délai',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    Text(
                      _paymentStarted ? 'En cours' : '$minutes:$seconds',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 28),
              Text(
                widget.confirmation.establishmentName,
                style: const TextStyle(
                  color: AppColors.primary,
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                ),
              ),
              Text(widget.confirmation.roomName),
              const SizedBox(height: 26),
              const Text(
                'Solde restant',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
              Text(
                amount,
                style: const TextStyle(
                  color: AppColors.primary,
                  fontSize: 30,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const Text('Aucune commission n’est appliquée à ce paiement.'),
              const SizedBox(height: 30),
              const Text(
                'Moyen de paiement',
                style: TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 12),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(
                    value: 'WAVE',
                    icon: PaymentProviderLogo(provider: 'WAVE'),
                    label: Text('Wave'),
                  ),
                  ButtonSegment(
                    value: 'DJAMO',
                    icon: PaymentProviderLogo(provider: 'DJAMO'),
                    label: Text('Djamo'),
                  ),
                ],
                selected: {_provider},
                onSelectionChanged: _paymentStarted
                    ? null
                    : (selection) =>
                        setState(() => _provider = selection.first),
              ),
              if (_error != null) ...[
                const SizedBox(height: 16),
                Text(
                  _error!,
                  style: const TextStyle(color: Color(0xFFE90B2F)),
                ),
              ],
              const SizedBox(height: 28),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed:
                      _paying || _paymentStarted || _remainingSeconds == 0
                          ? null
                          : _pay,
                  icon: _paying
                      ? const SizedBox.square(
                          dimension: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: AppColors.accent,
                          ),
                        )
                      : const Icon(Icons.open_in_new),
                  label: Text(
                    _paymentStarted
                        ? 'Paiement en cours de vérification'
                        : 'Payer $amount',
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
