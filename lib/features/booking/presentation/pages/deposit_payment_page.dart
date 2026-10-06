import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:opassage/core/api/dio_provider.dart';
import 'package:opassage/core/theme/app_theme.dart';
import 'package:opassage/core/widgets/opasseur_header_surface.dart';
import 'package:opassage/features/profile/premium_subscriptions_provider.dart';
import 'package:opassage/core/widgets/success_dialog.dart';
import 'package:opassage/core/widgets/payment_provider_logo.dart';
import 'package:opassage/features/booking/domain/models/deposit_initiation.dart';
import 'package:opassage/features/booking/domain/models/reservation.dart';
import 'package:opassage/features/booking/presentation/providers/booking_notifier.dart';
import 'package:opassage/features/booking/presentation/utils/reservation_period_format.dart';
import 'package:opassage/features/promocodes/domain/models/promo_code.dart';
import 'package:opassage/features/promocodes/presentation/providers/promo_code_providers.dart';

/// Flux de paiement de l'acompte d'une réservation APPROVED, en deux
/// étapes : choix du moyen de paiement, puis récapitulatif sécurisé.
class DepositPaymentPage extends ConsumerStatefulWidget {
  final Reservation reservation;

  const DepositPaymentPage({super.key, required this.reservation});

  @override
  ConsumerState<DepositPaymentPage> createState() => _DepositPaymentPageState();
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
      badgeChild: PaymentProviderLogo(
        provider: 'WAVE',
        width: 48,
        height: 48,
        borderRadius: 24,
      ),
    ),
    _PaymentMethod(
      provider: 'DJAMO',
      name: 'Djamo',
      description: 'Paiement par Carte visa',
      badgeColor: Colors.black,
      badgeChild: PaymentProviderLogo(
        provider: 'DJAMO',
        width: 48,
        height: 48,
        borderRadius: 24,
      ),
    ),
  ];

  int _step = 0;
  String _selectedProvider = 'WAVE';
  late String _phoneNumber;
  bool _isPaying = false;

  // Attente de la confirmation passerelle (webhook Wave) après
  // ouverture de l'URL de paiement.
  bool _awaitingGateway = false;
  DepositInitiation? _gatewayInitiation;
  int _pollGeneration = 0;

  // Flux Djamo manuel : lien statique + montant attendu unique +
  // déclaration (numéro, référence) vérifiée par un admin.
  DepositInitiation? _djamoInit;
  final _djamoPhoneController = TextEditingController();
  final _djamoRefController = TextEditingController();
  bool _isDeclaring = false;

  // Codes appliqués au paiement : un coupon PERCENTAGE (réduction du
  // total, un seul autorisé par réservation côté backend) et/ou un
  // crédit FIXED (ligne de paiement PROMO_CREDIT).
  final _promoController = TextEditingController();
  String? _discountCode;
  double _discountAmount = 0; // réduction sur le TOTAL (calcul serveur)
  String? _creditCode;
  double _creditRawApplicable = 0; // applicable brut retourné par validate
  bool _isApplyingCode = false;

  _PaymentMethod get _selectedMethod =>
      _methods.firstWhere((m) => m.provider == _selectedProvider);

  static double _round2(double v) => (v * 100).round() / 100;

  /// Acompte après coupon % — réplique applyDiscount côté backend :
  /// newDeposit = (total − discount) × 0,5 arrondi HALF_UP à 2 déc.
  double get _effectiveDeposit {
    if (_discountCode == null) return widget.reservation.depositAmount;
    final newTotal = widget.reservation.totalAmount - _discountAmount;
    return _round2(newTotal * 0.5);
  }

  /// Part de l'acompte couverte par le crédit FIXED.
  double get _creditApplied {
    if (_creditCode == null) return 0;
    final deposit = _effectiveDeposit;
    return _creditRawApplicable > deposit ? deposit : _creditRawApplicable;
  }

  double get _remaining {
    final remaining = _effectiveDeposit - _creditApplied;
    return remaining < 0 ? 0 : _round2(remaining);
  }

  bool get _hasPromo => _discountCode != null || _creditCode != null;

  bool get _promoCoversAll => _hasPromo && _remaining == 0;

  @override
  void initState() {
    super.initState();
    _phoneNumber =
        ref.read(sessionManagerProvider).currentUser?.phoneNumber ?? '';
  }

  @override
  void dispose() {
    _pollGeneration++; // stoppe la boucle de polling éventuelle
    _promoController.dispose();
    _djamoPhoneController.dispose();
    _djamoRefController.dispose();
    super.dispose();
  }

  Future<void> _applyPromo() async {
    final code = _promoController.text.trim();
    if (code.isEmpty || _isApplyingCode) return;

    setState(() => _isApplyingCode = true);
    try {
      // amountToPay = total : pour un PERCENTAGE, le serveur calcule
      // la réduction sur le total (même base que applyDiscount) ; pour
      // un FIXED, le montant est re-clampé à l'acompte côté client.
      final validation =
          await ref.read(promoCodeRepositoryProvider).validateCode(
                code: code,
                amountToPay: widget.reservation.totalAmount,
              );
      if (!mounted) return;

      if (!validation.valid) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(validation.message)),
        );
        return;
      }

      if (validation.isPercentageDiscount) {
        if (_discountCode != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Un seul coupon de réduction par réservation — '
                'retire celui déjà appliqué pour en changer.',
              ),
            ),
          );
          return;
        }
        setState(() {
          _discountCode = validation.code;
          _discountAmount = validation.applicableAmount;
          _promoController.clear();
        });
      } else {
        if (_creditCode != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Un seul code promo par paiement — retire celui '
                'déjà appliqué pour en changer.',
              ),
            ),
          );
          return;
        }
        setState(() {
          _creditCode = validation.code;
          _creditRawApplicable = validation.applicableAmount;
          _promoController.clear();
        });
      }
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
      if (mounted) setState(() => _isApplyingCode = false);
    }
  }

  Future<void> _showPromoCodesSheet() async {
    final selected = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => const _PromoCodesSheet(),
    );
    if (selected == null || !mounted) return;
    _promoController.text = selected;
    await _applyPromo();
  }

  void _removeDiscount() {
    setState(() {
      _discountCode = null;
      _discountAmount = 0;
    });
  }

  void _removeCredit() {
    setState(() {
      _creditCode = null;
      _creditRawApplicable = 0;
    });
  }

  void _goBack() {
    if (_djamoInit != null) {
      // Le paiement Djamo PENDING reste côté serveur : revenir ici
      // avec le même moyen de paiement le reprendra tel quel.
      setState(() => _djamoInit = null);
    } else if (_awaitingGateway) {
      // Quitter l'attente n'annule pas le paiement Wave en cours :
      // s'il aboutit, le webhook confirmera la réservation quand même.
      _pollGeneration++;
      setState(() {
        _gatewayInitiation = null;
        _awaitingGateway = false;
      });
    } else if (_step == 1) {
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
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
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
            onPressed: () => Navigator.of(context).pop(controller.text.trim()),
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
      final initiation =
          await ref.read(reservationRepositoryProvider).processDeposit(
                reservationId: widget.reservation.id,
                amount: _effectiveDeposit,
                provider: _remaining > 0 ? _selectedProvider : null,
                promoCode: _creditCode,
                promoAmount: _creditCode != null ? _creditApplied : null,
                discountCode: _discountCode,
              );
      if (!mounted) return;

      if (initiation != null && initiation.isManualDjamo) {
        // Lien Djamo manuel : montant attendu + déclaration.
        _djamoPhoneController.text = _phoneNumber;
        setState(() => _djamoInit = initiation);
        return;
      }

      if (initiation?.paymentUrl != null) {
        // Passerelle réelle : ouvrir le paiement puis attendre le webhook.
        final launched = await launchUrl(
          Uri.parse(initiation!.paymentUrl!),
          mode: LaunchMode.externalApplication,
        );
        if (!mounted) return;
        if (!launched) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Impossible d\'ouvrir la page de paiement'),
            ),
          );
          return;
        }
        setState(() {
          _gatewayInitiation = initiation;
          _awaitingGateway = true;
        });
        _startGatewayPolling();
        return;
      }

      // Mode simulation / paiement promo seul : confirmé immédiatement.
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
      final message = bookingErrorMessage(e);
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
        body: _awaitingGateway
            ? _buildWaitingStep()
            : _djamoInit != null
                ? _buildDjamoStep()
                : (_step == 0 ? _buildMethodStep() : _buildSummaryStep()),
      ),
    );
  }

  // ── Attente de confirmation passerelle ───────────

  Future<void> _startGatewayPolling() async {
    final generation = ++_pollGeneration;
    // ~3 minutes de polling (45 × 4 s) — le webhook Wave confirme
    // généralement en quelques secondes après le paiement.
    for (var i = 0; i < 45; i++) {
      await Future.delayed(const Duration(seconds: 4));
      if (!mounted || generation != _pollGeneration) return;
      final confirmed = await _checkGatewayStatus();
      if (confirmed || !mounted || generation != _pollGeneration) return;
    }
  }

  /// Vérifie le statut de la réservation ; retourne true si confirmée
  /// (le dialog de succès a alors été affiché et la page fermée).
  Future<bool> _checkGatewayStatus() async {
    try {
      final gateway = _gatewayInitiation;
      if (gateway != null && gateway.provider == 'DJAMO') {
        try {
          await ref
              .read(reservationRepositoryProvider)
              .refreshDjamoPayment(gateway.paymentId);
        } catch (_) {
          // Le webhook peut déjà avoir confirmé la réservation même si
          // la relecture Djamo ponctuelle est indisponible.
        }
      }
      final reservation = await ref
          .read(reservationRepositoryProvider)
          .getReservationById(widget.reservation.id);
      if (!mounted) return true;
      if (reservation.status == 'CONFIRMED') {
        _pollGeneration++;
        await showSuccessDialog(
          context,
          title: 'Paiement effectué',
          message: 'Ta réservation est confirmée.\n'
              'Ton QR code d\'accès est maintenant disponible.',
        );
        if (mounted) context.pop();
        return true;
      }
    } catch (_) {
      // Erreur réseau passagère : on retentera au prochain tour.
    }
    return false;
  }

  Widget _buildWaitingStep() {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircularProgressIndicator(color: AppColors.primary),
            const SizedBox(height: 28),
            Text(
              'Paiement ${_gatewayInitiation?.provider == 'DJAMO' ? 'Djamo' : 'Wave'} en cours…',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.primary,
                fontSize: 22,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              _gatewayInitiation?.provider == 'DJAMO'
                  ? 'Termine le paiement sur la page Djamo puis reviens ici — la confirmation est automatique.'
                  : 'Termine le paiement dans l\'application Wave puis reviens ici — la confirmation est automatique.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 14,
                fontWeight: FontWeight.w500,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 36),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: _checkGatewayStatus,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: AppColors.accent,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  elevation: 0,
                ),
                child: const Text(
                  'J\'ai payé — vérifier',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: _goBack,
              child: const Text(
                'Revenir au récapitulatif',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Étape Djamo : lien manuel + déclaration ──────

  Future<void> _openDjamoLink() async {
    final url = _djamoInit?.paymentUrl;
    if (url == null) return;
    final launched = await launchUrl(
      Uri.parse(url),
      mode: LaunchMode.externalApplication,
    );
    if (!mounted) return;
    if (!launched) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Impossible d\'ouvrir la page de paiement Djamo'),
        ),
      );
    }
  }

  Future<void> _submitDjamoDeclaration() async {
    final initiation = _djamoInit;
    if (initiation == null || _isDeclaring) return;

    final phone = _djamoPhoneController.text.trim();
    final reference = _djamoRefController.text.trim();
    if (phone.isEmpty || reference.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Renseigne le numéro utilisé et la référence de la '
            'transaction Djamo (visible sur ton reçu).',
          ),
        ),
      );
      return;
    }

    setState(() => _isDeclaring = true);
    try {
      await ref.read(reservationRepositoryProvider).declareDjamoPayment(
            paymentId: initiation.paymentId,
            payerPhoneNumber: phone,
            djamoTransactionReference: reference,
          );
      if (!mounted) return;
      await showSuccessDialog(
        context,
        title: 'Déclaration envoyée',
        message: 'Ton paiement va être vérifié par notre équipe.\n'
            'Ta réservation sera confirmée dès validation — tu '
            'recevras une notification.',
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
      if (mounted) setState(() => _isDeclaring = false);
    }
  }

  Widget _buildDjamoStep() {
    final initiation = _djamoInit!;
    final expected = initiation.expectedAmount ?? _remaining;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            OpasseurHeaderSurface(
              bottomSpacing: 8,
              child: Row(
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
                      'Paiement Djamo',
                      style: TextStyle(
                        color: AppColors.primary,
                        fontSize: 26,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            if (initiation.declared) ...[
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFF3FBEF),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFF2E9E4A)),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.hourglass_top,
                        color: Color(0xFF1D6B33), size: 20),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Une déclaration a déjà été envoyée pour ce '
                        'paiement — elle est en cours de vérification. '
                        'Tu peux la corriger ci-dessous si besoin.',
                        style: TextStyle(
                          color: Color(0xFF1D6B33),
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],

            // ── Montant exact à envoyer ─────────────
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Montant exact à envoyer',
                    style: TextStyle(
                      color: AppColors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    widget.reservation.formatPrice(expected),
                    style: const TextStyle(
                      color: AppColors.accent,
                      fontSize: 30,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Envoie exactement cette somme : les quelques '
                    'francs ajoutés à ton acompte permettent '
                    'd\'identifier ton paiement et d\'accélérer la '
                    'vérification.',
                    style: TextStyle(
                      color: AppColors.white,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // ── Étape 1 : payer via le lien ─────────
            const Text(
              '1. Paie via le lien Djamo',
              style: TextStyle(
                color: AppColors.primary,
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton.icon(
                onPressed: _openDjamoLink,
                icon: const Icon(Icons.open_in_new, size: 20),
                label: const Text(
                  'Ouvrir la page de paiement Djamo',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.black,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  elevation: 0,
                ),
              ),
            ),
            const SizedBox(height: 24),

            // ── Étape 2 : déclarer le paiement ──────
            const Text(
              '2. Déclare ton paiement',
              style: TextStyle(
                color: AppColors.primary,
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Une fois le paiement effectué, indique le numéro '
              'utilisé et la référence de la transaction (visible '
              'sur ton reçu Djamo).',
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
                fontWeight: FontWeight.w500,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 14),
            _DjamoField(
              controller: _djamoPhoneController,
              hint: 'Numéro utilisé pour payer',
              keyboardType: TextInputType.phone,
            ),
            const SizedBox(height: 12),
            _DjamoField(
              controller: _djamoRefController,
              hint: 'Référence de la transaction Djamo',
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 54,
              child: ElevatedButton(
                onPressed: _isDeclaring ? null : _submitDjamoDeclaration,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: AppColors.accent,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  elevation: 0,
                ),
                child: _isDeclaring
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.accent,
                        ),
                      )
                    : const Text(
                        'J\'ai payé — envoyer ma déclaration',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Ta réservation sera confirmée après vérification du '
              'paiement par notre équipe. Tu recevras une notification.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Étape 1 : choix du moyen de paiement ─────────

  Widget _buildMethodStep() {
    final isPremium = ref.watch(isOpasseurPremiumProvider);
    return Column(
      children: [
        // Entete adapte a l'abonnement opasseur.
        Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: isPremium ? AppColors.accent : AppColors.primary,
            borderRadius: const BorderRadius.only(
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
                        side: BorderSide(
                          color:
                              isPremium ? AppColors.primary : AppColors.accent,
                          width: 2,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: Icon(
                        Icons.arrow_back_ios_new,
                        color: isPremium ? AppColors.primary : AppColors.accent,
                        size: 18,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Text(
                    'Paiement',
                    style: TextStyle(
                      color: isPremium ? AppColors.primary : AppColors.accent,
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
                const SizedBox(height: 20),

                // ── Codes promo / coupons ───────────
                if (_discountCode == null || _creditCode == null) ...[
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: _showPromoCodesSheet,
                      icon: const Icon(
                        Icons.confirmation_number_outlined,
                        size: 18,
                      ),
                      label: const Text('Voir mes codes promo'),
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.primary,
                        padding: EdgeInsets.zero,
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          height: 48,
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          decoration: BoxDecoration(
                            color: AppColors.white,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: const Color(0xFFE2DEEB)),
                          ),
                          child: TextField(
                            controller: _promoController,
                            textCapitalization: TextCapitalization.characters,
                            decoration: const InputDecoration(
                              hintText: 'Code promo ou coupon (optionnel)',
                              border: InputBorder.none,
                              isDense: true,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      SizedBox(
                        height: 48,
                        child: ElevatedButton(
                          onPressed: _isApplyingCode ? null : _applyPromo,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: AppColors.accent,
                            padding: const EdgeInsets.symmetric(horizontal: 18),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                            elevation: 0,
                          ),
                          child: _isApplyingCode
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: AppColors.accent,
                                  ),
                                )
                              : const Text(
                                  'Appliquer',
                                  style: TextStyle(fontWeight: FontWeight.w700),
                                ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                ],
                if (_discountCode != null) ...[
                  _AppliedCodeChip(
                    label: 'Coupon $_discountCode : '
                        '-${widget.reservation.formatPrice(widget.reservation.depositAmount - _effectiveDeposit)} '
                        'sur l\'acompte',
                    onRemove: _removeDiscount,
                  ),
                  const SizedBox(height: 12),
                ],
                if (_creditCode != null) ...[
                  _AppliedCodeChip(
                    label: 'Code $_creditCode : '
                        '-${widget.reservation.formatPrice(_creditApplied)}',
                    onRemove: _removeCredit,
                  ),
                  const SizedBox(height: 12),
                ],
                const SizedBox(height: 8),

                // ── Moyens de paiement mobile ───────
                if (_promoCoversAll)
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.06),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Text(
                      'Ton code promo couvre la totalité de l\'acompte — '
                      'aucun paiement Mobile Money nécessaire.',
                      style: TextStyle(
                        color: AppColors.primary,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  )
                else ...[
                  if (_hasPromo) ...[
                    Text(
                      'Reste à payer : '
                      '${widget.reservation.formatPrice(_remaining)}',
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  for (final method in _methods) ...[
                    _MethodCard(
                      method: method,
                      selected: _selectedProvider == method.provider,
                      onTap: () =>
                          setState(() => _selectedProvider = method.provider),
                    ),
                    const SizedBox(height: 16),
                  ],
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

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            OpasseurHeaderSurface(
              bottomSpacing: 8,
              child: Row(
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
            if (_remaining > 0)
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
              )
            else
              Row(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: const BoxDecoration(
                      color: AppColors.accent,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.confirmation_number_outlined,
                      color: AppColors.primary,
                      size: 26,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Crédit promo',
                          style: TextStyle(
                            color: AppColors.primary,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          [
                            if (_creditCode != null) 'Code $_creditCode',
                            if (_discountCode != null) 'Coupon $_discountCode',
                          ].join(' • '),
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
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
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              child: Column(
                children: [
                  _SummaryRow(
                    label: 'Formule choisie',
                    value: _pricingLabel(reservation.pricingType),
                  ),
                  const Divider(color: AppColors.primary, height: 1),
                  _SummaryRow(
                    label: 'Arrivée',
                    value: reservationDateTimeLabel(reservation.checkInAt),
                  ),
                  const Divider(color: AppColors.primary, height: 1),
                  _SummaryRow(
                    label: 'Départ',
                    value: reservationDateTimeLabel(reservation.checkOutAt),
                  ),
                  const Divider(color: AppColors.primary, height: 1),
                  _SummaryRow(
                    label: 'Durée',
                    value: reservationDurationLabel(reservation),
                  ),
                  const Divider(color: AppColors.primary, height: 1),
                  if (_hasPromo) ...[
                    _SummaryRow(
                      label: 'Acompte',
                      value: reservation.depositLabel,
                    ),
                    if (_discountCode != null) ...[
                      const Divider(color: AppColors.primary, height: 1),
                      _SummaryRow(
                        label: 'Coupon ($_discountCode)',
                        value:
                            '-${reservation.formatPrice(reservation.depositAmount - _effectiveDeposit)}',
                        valueColor: const Color(0xFF2E9E4A),
                      ),
                    ],
                    if (_creditCode != null) ...[
                      const Divider(color: AppColors.primary, height: 1),
                      _SummaryRow(
                        label: 'Code promo ($_creditCode)',
                        value: '-${reservation.formatPrice(_creditApplied)}',
                        valueColor: const Color(0xFF2E9E4A),
                      ),
                    ],
                    const Divider(color: AppColors.primary, height: 1),
                    _SummaryRow(
                      label: _remaining > 0
                          ? 'À payer via ${_selectedMethod.name}'
                          : 'Reste à payer',
                      value: reservation.formatPrice(_remaining),
                      valueColor: AppColors.primary,
                    ),
                  ] else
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

class _DjamoField extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final TextInputType? keyboardType;

  const _DjamoField({
    required this.controller,
    required this.hint,
    this.keyboardType,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 52,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2DEEB)),
      ),
      child: Center(
        child: TextField(
          controller: controller,
          keyboardType: keyboardType,
          decoration: InputDecoration(
            hintText: hint,
            border: InputBorder.none,
            isDense: true,
          ),
        ),
      ),
    );
  }
}

class _AppliedCodeChip extends StatelessWidget {
  final String label;
  final VoidCallback onRemove;

  const _AppliedCodeChip({required this.label, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFF3FBEF),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFF2E9E4A)),
      ),
      child: Row(
        children: [
          const Icon(Icons.check_circle, color: Color(0xFF2E9E4A), size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                color: Color(0xFF1D6B33),
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          GestureDetector(
            onTap: onRemove,
            child: const Icon(Icons.close, color: Color(0xFF1D6B33), size: 20),
          ),
        ],
      ),
    );
  }
}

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
      clipBehavior: Clip.antiAlias,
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
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(
                color: valueColor ?? AppColors.textPrimary,
                fontSize: 15,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Bottom sheet "Mes codes promo" ──────────────────

class _PromoCodesSheet extends ConsumerWidget {
  const _PromoCodesSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final codesAsync = ref.watch(myPromoCodesProvider);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.greyLight,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Mes codes promo',
              style: TextStyle(
                color: AppColors.primary,
                fontSize: 18,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 14),
            ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.5,
              ),
              child: codesAsync.when(
                loading: () => const Padding(
                  padding: EdgeInsets.symmetric(vertical: 30),
                  child: Center(
                    child: CircularProgressIndicator(color: AppColors.primary),
                  ),
                ),
                error: (_, __) => const Padding(
                  padding: EdgeInsets.symmetric(vertical: 30),
                  child: Center(
                    child: Text(
                      'Impossible de charger tes codes.',
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                  ),
                ),
                data: (codes) {
                  final usable =
                      codes.where((c) => c.isUsable).toList(growable: false);

                  if (usable.isEmpty) {
                    return const Padding(
                      padding: EdgeInsets.symmetric(vertical: 30),
                      child: Center(
                        child: Text(
                          "Aucun code promo utilisable pour l'instant.",
                          textAlign: TextAlign.center,
                          style: TextStyle(color: AppColors.textSecondary),
                        ),
                      ),
                    );
                  }

                  return ListView.separated(
                    shrinkWrap: true,
                    physics: const ClampingScrollPhysics(),
                    itemCount: usable.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (_, i) => _PromoCodeTile(promoCode: usable[i]),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PromoCodeTile extends StatelessWidget {
  final PromoCode promoCode;

  const _PromoCodeTile({required this.promoCode});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () => Navigator.of(context).pop(promoCode.code),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.primary.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    promoCode.displayTitle,
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w800,
                      fontSize: 14.5,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Code ${promoCode.code} · ${promoCode.categoryLabel}',
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              promoCode.valueLabel,
              style: const TextStyle(
                color: AppColors.primary,
                fontWeight: FontWeight.w900,
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
