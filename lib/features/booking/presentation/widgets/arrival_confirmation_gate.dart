import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:opassage/core/api/dio_provider.dart';
import 'package:opassage/core/router/app_router.dart';
import 'package:opassage/core/theme/app_theme.dart';
import 'package:opassage/features/booking/domain/models/arrival_confirmation.dart';
import 'package:opassage/features/booking/presentation/providers/booking_notifier.dart';
import 'package:opassage/shared/models/user_role.dart';

class ArrivalConfirmationGate extends ConsumerStatefulWidget {
  final Widget child;

  const ArrivalConfirmationGate({super.key, required this.child});

  @override
  ConsumerState<ArrivalConfirmationGate> createState() =>
      _ArrivalConfirmationGateState();
}

class _ArrivalConfirmationGateState
    extends ConsumerState<ArrivalConfirmationGate> with WidgetsBindingObserver {
  Timer? _pollTimer;
  Timer? _ticker;
  ArrivalConfirmation? _confirmation;
  bool _checking = false;
  bool _submitting = false;
  bool _navigatingToPayment = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _pollTimer = Timer.periodic(
      const Duration(seconds: 15),
      (_) => _check(),
    );
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || _confirmation == null) return;
      setState(() {});
      if (_remainingSeconds == 0) _check();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _check());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _check();
  }

  bool get _isOpasseur {
    final user = ref.read(sessionManagerProvider).currentUser;
    return user?.roles.contains(UserRole.opasseur) ?? false;
  }

  int get _remainingSeconds {
    final deadline = _confirmation?.localDeadline;
    if (deadline == null) return 0;
    final seconds = deadline.difference(DateTime.now()).inSeconds + 1;
    return seconds.clamp(0, 300).toInt();
  }

  Future<void> _check() async {
    if (_checking || !_isOpasseur || _navigatingToPayment) return;
    _checking = true;
    try {
      final confirmation = await ref
          .read(reservationRepositoryProvider)
          .getPendingArrivalConfirmation();
      if (!mounted) return;
      setState(() => _confirmation = confirmation);
      if (confirmation?.status == 'AWAITING_PAYMENT') {
        await _openPayment(confirmation!);
      }
    } catch (_) {
      // La prochaine reprise ou interrogation réessaiera sans masquer l'app.
    } finally {
      _checking = false;
    }
  }

  Future<void> _respond(bool coming) async {
    final current = _confirmation;
    if (current == null || _submitting) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final updated = await ref
          .read(reservationRepositoryProvider)
          .respondToArrivalConfirmation(
            reservationId: current.reservationId,
            coming: coming,
          );
      if (!mounted) return;
      if (!coming || updated.status != 'AWAITING_PAYMENT') {
        setState(() => _confirmation = null);
        return;
      }
      setState(() => _confirmation = updated);
      await _openPayment(updated);
    } catch (_) {
      if (mounted) {
        setState(() {
          _error =
              'La réponse n’a pas pu être envoyée. Vérifie ta connexion et réessaie.';
        });
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _openPayment(ArrivalConfirmation confirmation) async {
    if (_navigatingToPayment) return;
    setState(() => _navigatingToPayment = true);
    await ref.read(routerProvider).push(
          AppRoutes.finalPayment,
          extra: confirmation,
        );
    if (!mounted) return;
    setState(() => _navigatingToPayment = false);
    await _check();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pollTimer?.cancel();
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final confirmation = _confirmation;
    return PopScope(
      canPop: confirmation == null || _navigatingToPayment,
      child: Stack(
        children: [
          widget.child,
          if (confirmation != null && !_navigatingToPayment) ...[
            const ModalBarrier(dismissible: false, color: Color(0xB3000000)),
            Center(
              child: _ArrivalDialog(
                confirmation: confirmation,
                remainingSeconds: _remainingSeconds,
                submitting: _submitting,
                error: _error,
                onNo: () => _respond(false),
                onYes: () => _respond(true),
                onContinue: () => _openPayment(confirmation),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ArrivalDialog extends StatelessWidget {
  final ArrivalConfirmation confirmation;
  final int remainingSeconds;
  final bool submitting;
  final String? error;
  final VoidCallback onNo;
  final VoidCallback onYes;
  final VoidCallback onContinue;

  const _ArrivalDialog({
    required this.confirmation,
    required this.remainingSeconds,
    required this.submitting,
    required this.error,
    required this.onNo,
    required this.onYes,
    required this.onContinue,
  });

  @override
  Widget build(BuildContext context) {
    final minutes = remainingSeconds ~/ 60;
    final seconds = (remainingSeconds % 60).toString().padLeft(2, '0');
    final awaitingPayment = confirmation.status == 'AWAITING_PAYMENT';
    return Material(
      color: Colors.transparent,
      child: Container(
        width: MediaQuery.sizeOf(context).width.clamp(280, 420).toDouble(),
        margin: const EdgeInsets.all(24),
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.schedule, color: Color(0xFFE90B2F), size: 44),
            const SizedBox(height: 14),
            Text(
              awaitingPayment
                  ? 'Finalise ta confirmation'
                  : 'Confirme ta présence',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.primary,
                fontSize: 21,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              '${confirmation.establishmentName} · ${confirmation.roomName}',
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            Text(
              awaitingPayment
                  ? 'Paie le solde restant sans commission avant la fin du délai.'
                  : 'La moitié de ton séjour est atteinte. Confirme ta présence et règle le solde sans commission avant la fin du délai. Sans réponse, la réservation sera annulée et l’acompte versé à l’hôte.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 18),
            Text(
              '$minutes:$seconds',
              style: const TextStyle(
                color: Color(0xFFE90B2F),
                fontSize: 30,
                fontWeight: FontWeight.w900,
              ),
            ),
            if (error != null) ...[
              const SizedBox(height: 12),
              Text(
                error!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Color(0xFFE90B2F),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
            const SizedBox(height: 20),
            if (submitting)
              const CircularProgressIndicator(color: AppColors.primary)
            else if (awaitingPayment)
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: remainingSeconds > 0 ? onContinue : null,
                  child: const Text('Continuer le paiement'),
                ),
              )
            else
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: remainingSeconds > 0 ? onNo : null,
                      child: const Text('Non'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: remainingSeconds > 0 ? onYes : null,
                      child: const Text('Oui'),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
