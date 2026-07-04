import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:opassage/core/api/dio_provider.dart';
import 'package:opassage/core/theme/app_theme.dart';
import 'package:opassage/core/widgets/success_dialog.dart';
import 'package:opassage/features/booking/domain/models/reservation.dart';
import 'package:opassage/features/booking/presentation/providers/booking_notifier.dart';

/// Flux de paiement de l'acompte d'une réservation APPROVED, en deux
/// étapes : choix du moyen de paiement, puis récapitulatif sécurisé.
class DepositPaymentPage extends ConsumerStatefulWidget {
  final Reservation reservation;

  const DepositPaymentPage({super.key, required this.reservation});

  @override
  ConsumerState<DepositPaymentPage> createState() =>
      _DepositPaymentPageState();
}

class _PaymentMethod {
  final String provider;
  final String name;
  final String description;
  final Color badgeColor;
  final Widget badgeChild;

  const _PaymentMethod({
    required this.provider,
    required this.name,
    required this.description,
    required this.badgeColor,
    required this.badgeChild,
  });
}

class _DepositPaymentPageState extends ConsumerState<DepositPaymentPage> {
  static const _background = Color(0xFFF8F7FC);

  static const _methods = <_PaymentMethod>[
    _PaymentMethod(
      provider: 'WAVE',
      name: 'Wave',
      description: 'Paiement Mobile Money',
      badgeColor: Color(0xFF1DC4FF),
      badgeChild: Icon(Icons.waves, color: Colors.white, size: 22),
    ),
    _PaymentMethod(
      provider: 'DJAMO',
      name: 'Djamo',
      description: 'Paiement par Carte visa',
      badgeColor: Colors.black,
      badgeChild: Text(
        'd',
        style: TextStyle(
          color: Colors.white,
          fontSize: 22,
          fontWeight: FontWeight.w900,
          fontStyle: FontStyle.italic,
        ),
      ),
    ),
  ];

  int _step = 0;
  String _selectedProvider = 'WAVE';
  late String _phoneNumber;
  bool _isPaying = false;

  _PaymentMethod get _selectedMethod =>
      _methods.firstWhere((m) => m.provider == _selectedProvider);

  @override
  void initState() {
    super.initState();
    _phoneNumber =
        ref.read(sessionManagerProvider).currentUser?.phoneNumber ?? '';
  }

  void _goBack() {
    if (_step == 1) {
      setState(() => _step = 0);
    } else {
      context.pop();
    }
  }

  Future<void> _editPhone() async {
    final controller = TextEditingController(text: _phoneNumber);
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text('Numéro de paiement'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.phone,
          decoration: const InputDecoration(hintText: '+225 07 07 07 07 07'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () =>
                Navigator.of(context).pop(controller.text.trim()),
            child: const Text('OK'),
          ),
        ],
      ),
    );
    if (result != null && result.isNotEmpty) {
      setState(() => _phoneNumber = result);
    }
  }

  Future<void> _pay() async {
    if (_isPaying) return;
    setState(() => _isPaying = true);
    try {
      await ref.read(reservationRepositoryProvider).processDeposit(
            reservationId: widget.reservation.id,
            provider: _selectedProvider,
            amount: widget.reservation.depositAmount,
          );
      if (!mounted) return;
      await showSuccessDialog(
        context,
        title: 'Paiement effectué',
        message: 'Ta réservation est confirmée.\n'
            'Ton QR code d\'accès est maintenant disponible.',
      );
      if (!mounted) return;
      context.pop();
    } catch (e) {
      if (!mounted) return;
      var message = e.toString();
      if (message.startsWith('Exception: ')) {
        message = message.substring('Exception: '.length);
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
    } finally {
      if (mounted) setState(() => _isPaying = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        _goBack();
      },
      child: Scaffold(
        backgroundColor: _background,
        body: _step == 0 ? _buildMethodStep() : _buildSummaryStep(),
      ),
    );
  }

  // ── Étape 1 : choix du moyen de paiement ─────────

  Widget _buildMethodStep() {
    return Column(
      children: [
        // Header violet arrondi
        Container(
          width: double.infinity,
          decoration: const BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.only(
              bottomLeft: Radius.circular(28),
              bottomRight: Radius.circular(28),
            ),
          ),
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
              child: Row(
                children: [
                  SizedBox(
                    width: 44,
                    height: 44,
                    child: OutlinedButton(
                      onPressed: _goBack,
                      style: OutlinedButton.styleFrom(
                        padding: EdgeInsets.zero,
                        side: const BorderSide(
                            color: AppColors.accent, width: 2),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Icon(
                        Icons.arrow_back_ios_new,
                        color: AppColors.accent,
                        size: 18,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  const Text(
                    'Paiement',
                    style: TextStyle(
                      color: AppColors.accent,
                      fontSize: 26,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 28, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Moyen de paiement',
                  style: TextStyle(
                    color: AppColors.primary,
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Je choisis comment je désire payer ma réservation',
                  style: TextStyle(
                    color: AppColors.primary,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 24),
                for (final method in _methods) ...[
                  _MethodCard(
                    method: method,
                    selected: _selectedProvider == method.provider,
                    onTap: () => setState(
                        () => _selectedProvider = method.provider),
                  ),
                  const SizedBox(height: 16),
                ],
              ],
            ),
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: SizedBox(
              width: double.infinity,
              height: 54,
              child: ElevatedButton(
                onPressed: () => setState(() => _step = 1),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: AppColors.accent,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  elevation: 0,
                ),
                child: const Text(
                  'Suivant',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ── Étape 2 : récapitulatif sécurisé ─────────────

  Widget _buildSummaryStep() {
    final reservation = widget.reservation;
    final dateFormat = DateFormat('dd MMM', 'fr_FR');
    final period = '${dateFormat.format(reservation.checkInAt)} - '
        '${dateFormat.format(reservation.checkOutAt)}';

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                SizedBox(
                  width: 48,
                  height: 48,
                  child: OutlinedButton(
                    onPressed: _goBack,
                    style: OutlinedButton.styleFrom(
                      padding: EdgeInsets.zero,
                      side: const BorderSide(
                          color: AppColors.primary, width: 2),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: const Icon(
                      Icons.arrow_back_ios_new,
                      color: AppColors.primary,
                      size: 20,
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                const Expanded(
                  child: Text(
                    'Paiement sécurisé',
                    style: TextStyle(
                      color: AppColors.primary,
                      fontSize: 26,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 30),
            Text(
              'Commande #${reservation.reservationNumber}',
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                _MethodBadge(method: _selectedMethod, size: 52),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _selectedMethod.name,
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        _phoneNumber.isEmpty
                            ? 'Numéro non renseigné'
                            : _phoneNumber,
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: _editPhone,
                  icon: const Icon(
                    Icons.edit_outlined,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Container(
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.primary, width: 1.4),
              ),
              padding: const EdgeInsets.symmetric(
                  horizontal: 20, vertical: 8),
              child: Column(
                children: [
                  _SummaryRow(
                    label: 'Formule choisie',
                    value: _pricingLabel(reservation.pricingType),
                  ),
                  const Divider(color: AppColors.primary, height: 1),
                  _SummaryRow(label: 'Période', value: period),
                  const Divider(color: AppColors.primary, height: 1),
                  _SummaryRow(
                    label: 'Montant payé',
                    value: reservation.depositLabel,
                    valueColor: AppColors.primary,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 36),
            SizedBox(
              width: double.infinity,
              height: 54,
              child: ElevatedButton(
                onPressed: _isPaying ? null : _pay,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: AppColors.accent,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  elevation: 0,
                ),
                child: _isPaying
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.accent,
                        ),
                      )
                    : const Text(
                        'Valider',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static String _pricingLabel(String pricingType) {
    switch (pricingType) {
      case 'REPOS':
        return 'Repos';
      case 'HALF_DAY':
        return 'Demi-journée';
      case 'SHORT_STAY':
        return 'Court séjour';
      case 'LONG_STAY':
        return 'Long séjour';
      default:
        return pricingType;
    }
  }
}

// ── Widgets ────────────────────────────────────────

class _MethodCard extends StatelessWidget {
  final _PaymentMethod method;
  final bool selected;
  final VoidCallback onTap;

  const _MethodCard({
    required this.method,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: AppColors.primary,
            width: selected ? 2.2 : 1.2,
          ),
        ),
        child: Row(
          children: [
            _MethodBadge(method: method, size: 48),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    method.name,
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    method.description,
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              selected ? Icons.check_circle : Icons.chevron_right,
              color: AppColors.primary,
            ),
          ],
        ),
      ),
    );
  }
}

class _MethodBadge extends StatelessWidget {
  final _PaymentMethod method;
  final double size;

  const _MethodBadge({required this.method, required this.size});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: method.badgeColor,
        shape: BoxShape.circle,
      ),
      child: Center(child: method.badgeChild),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;

  const _SummaryRow({
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 15,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              color: valueColor ?? AppColors.textPrimary,
              fontSize: 15,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}
