import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:opassage/core/router/app_router.dart';
import 'package:opassage/core/theme/app_theme.dart';
import 'package:opassage/core/widgets/app_network_image.dart';
import 'package:opassage/features/booking/domain/models/reservation.dart';
import 'package:opassage/features/booking/domain/models/booking_pricing.dart';
import 'package:opassage/features/booking/presentation/providers/booking_notifier.dart';
import 'package:opassage/features/room/domain/models/room_detail.dart';

class BookingPageArguments {
  final RoomDetail room;
  final List<String> pricingTypes;

  const BookingPageArguments({
    required this.room,
    this.pricingTypes = const [],
  });
}

class BookingPage extends ConsumerStatefulWidget {
  final RoomDetail room;
  final List<String> pricingTypes;

  const BookingPage({
    super.key,
    required this.room,
    this.pricingTypes = const [],
  });

  List<RoomPricing> get visiblePricings => room.pricingsForTypes(pricingTypes);

  @override
  ConsumerState<BookingPage> createState() => _BookingPageState();
}

class _BookingPageState extends ConsumerState<BookingPage> {
  RoomPricing? _selectedPricing;
  DateTime _checkInAt = DateTime.now().add(const Duration(hours: 1));
  int _guestCount = 1;
  final _specialRequestsController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  String? _dateTimeError;

  @override
  void initState() {
    super.initState();
    // Présélectionner uniquement un tarif correspondant à la recherche.
    final visiblePricings = widget.visiblePricings;
    if (visiblePricings.isNotEmpty) {
      _selectedPricing = visiblePricings.first;
      _applyPricingStartTime(_selectedPricing!);
    }
    _dateTimeError = _checkInValidationMessage();
  }

  @override
  void dispose() {
    _specialRequestsController.dispose();
    super.dispose();
  }

  // ── Helpers ──────────────────────────────────────

  String _formatDate(DateTime dt) =>
      DateFormat('EEE d MMM yyyy', 'fr_FR').format(dt);

  String _formatTime(DateTime dt) => DateFormat('HH:mm').format(dt);

  String _formatPrice(double p) {
    final s = p.round().toString();
    final buf = StringBuffer();
    for (int i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) buf.write(' ');
      buf.write(s[i]);
    }
    return '${buf.toString()} FCFA';
  }

  bool _isWeekend(DateTime date) => isWeekendBookingDate(date);

  double _priceForDate(RoomPricing pricing, DateTime date) =>
      _isWeekend(date) ? pricing.weekendPrice : pricing.weekdayPrice;

  String? _weekendPricingMessage() {
    if (_selectedPricing == null || !_isWeekend(_checkInAt)) return null;
    return 'Tarif weekend appliqué automatiquement du vendredi au dimanche.';
  }

  // ── Date/time picker ─────────────────────────────

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _checkInAt,
      firstDate: now,
      lastDate: now.add(const Duration(days: 365)),
      locale: const Locale('fr'),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.light(
            primary: AppColors.primary,
            onPrimary: Colors.white,
            onSurface: AppColors.textPrimary,
          ),
        ),
        child: child!,
      ),
    );
    if (picked != null) {
      setState(() {
        _checkInAt = DateTime(
          picked.year,
          picked.month,
          picked.day,
          _checkInAt.hour,
          _checkInAt.minute,
        );
        final pricing = _selectedPricing;
        if (pricing != null) {
          _applyPricingStartTime(pricing);
        }
        _dateTimeError = _checkInValidationMessage();
      });
    }
  }

  Future<void> _pickTime() async {
    if (_selectedPricing?.isHalfDay == true &&
        _selectedPricing?.startTime != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Le tarif demi journee impose un creneau fixe'),
        ),
      );
      return;
    }

    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: _checkInAt.hour, minute: _checkInAt.minute),
      initialEntryMode: TimePickerEntryMode.inputOnly,
      helpText: "Saisis l'heure d'arrivee",
      hourLabelText: 'Heure',
      minuteLabelText: 'Minute',
      errorInvalidText: 'Saisis une heure valide entre 00:00 et 23:59',
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColors.primary,
              onPrimary: Colors.white,
              onSurface: AppColors.textPrimary,
            ),
          ),
          child: child!,
        ),
      ),
    );
    if (picked != null) {
      setState(() {
        _checkInAt = DateTime(
          _checkInAt.year,
          _checkInAt.month,
          _checkInAt.day,
          picked.hour,
          picked.minute,
        );
        _dateTimeError = _checkInValidationMessage();
      });
    }
  }

  // ── Submit ───────────────────────────────────────

  void _submit() {
    if (_selectedPricing == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Sélectionnez un tarif')),
      );
      return;
    }
    final checkInAt = _checkInForPricing(_selectedPricing!);
    final dateTimeError = _checkInValidationMessage(checkInAt: checkInAt);
    if (dateTimeError != null) {
      setState(() => _dateTimeError = dateTimeError);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(dateTimeError),
            behavior: SnackBarBehavior.floating,
          ),
        );
      return;
    }
    ref.read(bookingNotifierProvider.notifier).confirm(
          roomId: widget.room.id,
          roomPricingId: _selectedPricing!.id,
          checkInAt: checkInAt,
          guestCount: _guestCount,
          specialRequests: _specialRequestsController.text.trim(),
        );
  }

  void _selectPricing(RoomPricing pricing) {
    setState(() {
      _selectedPricing = pricing;
      _applyPricingStartTime(pricing);
      _dateTimeError = _checkInValidationMessage();
    });
  }

  DateTime _checkInForPricing(RoomPricing pricing) {
    final start = _parseTime(pricing.startTime);
    if (!pricing.isHalfDay || start == null) return _checkInAt;
    return DateTime(
      _checkInAt.year,
      _checkInAt.month,
      _checkInAt.day,
      start.hour,
      start.minute,
    );
  }

  void _applyPricingStartTime(RoomPricing pricing) {
    _checkInAt = _checkInForPricing(pricing);
  }

  String? _checkInValidationMessage({DateTime? checkInAt}) {
    final pricing = _selectedPricing;
    final effectiveCheckIn = checkInAt ??
        (pricing == null ? _checkInAt : _checkInForPricing(pricing));
    final now = DateTime.now();
    if (effectiveCheckIn.isAfter(now)) return null;

    final today = DateUtils.isSameDay(effectiveCheckIn, now);
    if (pricing?.isHalfDay == true && pricing?.startTime != null) {
      return today
          ? 'Ce creneau est deja passe aujourd’hui. Choisis une autre date.'
          : 'Ce creneau est deja passe. Choisis une date a venir.';
    }
    if (today) {
      final nextMinute = now.add(const Duration(minutes: 1));
      return 'Cette heure est deja passee. Pour aujourd’hui, saisis une heure '
          'apres ${_formatTime(nextMinute)}.';
    }
    return 'La date et l’heure d’arrivee doivent etre dans le futur.';
  }

  TimeOfDay? _parseTime(String? value) {
    if (value == null || value.isEmpty) return null;
    final parts = value.split(':');
    if (parts.length < 2) return null;
    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);
    if (hour == null || minute == null) return null;
    return TimeOfDay(hour: hour, minute: minute);
  }

  // ── Build ────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final bookingState = ref.watch(bookingNotifierProvider);
    final visiblePricings = widget.visiblePricings;

    // Afficher le succès
    if (bookingState.status == BookingStatus.success &&
        bookingState.reservation != null) {
      return _SuccessPage(
        reservation: bookingState.reservation!,
        onPay: () {
          final reservation = bookingState.reservation!;
          ref.read(bookingNotifierProvider.notifier).reset();
          context.push(AppRoutes.depositPayment, extra: reservation);
        },
        onOrders: () {
          ref.read(bookingNotifierProvider.notifier).reset();
          context.go(AppRoutes.orders);
        },
        onHome: () {
          ref.read(bookingNotifierProvider.notifier).reset();
          context.go(AppRoutes.home);
        },
      );
    }

    final isLoading = bookingState.status == BookingStatus.loading;
    final firstPhoto = widget.room.sortedPhotos.isNotEmpty
        ? widget.room.sortedPhotos.first.photoUrl
        : null;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        elevation: 0,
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
      body: Form(
        key: _formKey,
        child: CustomScrollView(
          slivers: [
            // ── En-tête chambre ───────────────────
            SliverToBoxAdapter(
              child: _RoomHeader(
                room: widget.room,
                photoUrl: firstPhoto,
              ),
            ),

            // ── Sélection tarif ───────────────────
            if (visiblePricings.isNotEmpty)
              SliverToBoxAdapter(
                child: _Section(
                  title: 'Tarif',
                  child: SizedBox(
                    height: 172,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: visiblePricings.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 10),
                      itemBuilder: (_, i) {
                        final p = visiblePricings[i];
                        final isSelected = _selectedPricing?.id == p.id;
                        return _PricingChip(
                          pricing: p,
                          isSelected: isSelected,
                          onTap: () => _selectPricing(p),
                        );
                      },
                    ),
                  ),
                ),
              ),

            // ── Date & heure d'arrivée ────────────
            SliverToBoxAdapter(
              child: _Section(
                title: 'Date et heure d\'arrivée',
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: _PickerButton(
                              icon: Icons.calendar_today_outlined,
                              label: 'Date',
                              value: _formatDate(_checkInAt),
                              onTap: _pickDate,
                              hasError: _dateTimeError != null,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _PickerButton(
                              icon: Icons.keyboard_alt_outlined,
                              label: _selectedPricing?.isHalfDay == true
                                  ? 'Heure fixe'
                                  : 'Saisir l’heure',
                              value: _formatTime(_checkInAt),
                              onTap: _pickTime,
                              hasError: _dateTimeError != null,
                            ),
                          ),
                        ],
                      ),
                      if (_dateTimeError != null) ...[
                        const SizedBox(height: 8),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.error_outline,
                              size: 17,
                              color: Colors.red.shade700,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                _dateTimeError!,
                                style: TextStyle(
                                  color: Colors.red.shade700,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),

            // ── Nombre de personnes ───────────────
            SliverToBoxAdapter(
              child: _Section(
                title: 'Nombre de personnes',
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: _GuestStepper(
                    count: _guestCount,
                    max: widget.room.capacity,
                    onChanged: (v) => setState(() => _guestCount = v),
                  ),
                ),
              ),
            ),

            // ── Demandes spéciales ────────────────
            SliverToBoxAdapter(
              child: _Section(
                title: 'Demandes spéciales (facultatif)',
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: TextFormField(
                    controller: _specialRequestsController,
                    maxLines: 3,
                    decoration: InputDecoration(
                      hintText: 'Allergies, préférences, arrivée tardive…',
                      hintStyle: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 13,
                      ),
                      filled: true,
                      fillColor: AppColors.white,
                      contentPadding: const EdgeInsets.all(14),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide:
                            BorderSide(color: AppColors.greyLight, width: 1),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(
                            color: AppColors.primary, width: 1.5),
                      ),
                    ),
                  ),
                ),
              ),
            ),

            // ── Récapitulatif ─────────────────────
            if (_selectedPricing != null)
              SliverToBoxAdapter(
                child: _SummaryCard(
                  room: widget.room,
                  pricing: _selectedPricing!,
                  checkInAt: _checkInAt,
                  guestCount: _guestCount,
                  formatPrice: _formatPrice,
                  displayedPrice: _priceForDate(_selectedPricing!, _checkInAt),
                  isWeekendPrice: _isWeekend(_checkInAt),
                ),
              ),

            // Erreur
            if (bookingState.status == BookingStatus.error &&
                bookingState.error != null)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.red.shade50,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.red.shade200),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.error_outline,
                            color: Colors.red.shade700, size: 18),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            bookingState.error!,
                            style: TextStyle(
                              color: Colors.red.shade700,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

            // Espace bas
            const SliverToBoxAdapter(child: SizedBox(height: 120)),
          ],
        ),
      ),

      // ── Bouton confirmer (persistant) ──────────
      bottomNavigationBar: _ConfirmButton(
        isLoading: isLoading,
        enabled: _selectedPricing != null && !isLoading,
        infoMessage: _weekendPricingMessage(),
        onTap: _submit,
      ),
    );
  }
}

// ── En-tête chambre ───────────────────────────────

class _RoomHeader extends StatelessWidget {
  final RoomDetail room;
  final String? photoUrl;

  const _RoomHeader({required this.room, this.photoUrl});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.white,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: SizedBox(
              width: 80,
              height: 80,
              child: AppNetworkImage(
                imageUrl: photoUrl,
                width: 80,
                height: 80,
                fallback: _placeholder(),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (room.establishmentName != null)
                  Text(
                    room.establishmentName!,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                const SizedBox(height: 4),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    room.name,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (room.isExpress) ...[
                  const SizedBox(height: 4),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColors.accent,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Text(
                      'Express',
                      style: TextStyle(
                        fontSize: 10,
                        color: AppColors.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(height: 3),
                  const Text(
                    'Paiement direct avec Premium',
                    style:
                        TextStyle(fontSize: 11, color: AppColors.textSecondary),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _placeholder() => Container(
        color: AppColors.primary.withValues(alpha: 0.08),
        child: const Center(
          child: Icon(Icons.hotel_outlined, color: AppColors.primary, size: 32),
        ),
      );
}

// ── Section wrapper ───────────────────────────────

class _Section extends StatelessWidget {
  final String title;
  final Widget child;

  const _Section({required this.title, required this.child});

  bool get _isPrimaryTitle =>
      title == 'Tarif' ||
      title.startsWith('Date et heure') ||
      title.startsWith('Demandes');

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: Text(
              title,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color:
                    _isPrimaryTitle ? AppColors.primary : AppColors.textPrimary,
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

// ── Chip tarif ────────────────────────────────────

class _PricingChip extends StatelessWidget {
  final RoomPricing pricing;
  final bool isSelected;
  final VoidCallback onTap;

  const _PricingChip({
    required this.pricing,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        width: 210,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : AppColors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? AppColors.primary : AppColors.greyLight,
            width: isSelected ? 2 : 1,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.2),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ]
              : [],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              pricing.typeLabel,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: isSelected ? AppColors.accent : AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              pricing.durationLabel,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: isSelected ? AppColors.white : AppColors.primary,
              ),
            ),
            const SizedBox(height: 8),
            _PricingPriceLine(
              label: 'Semaine',
              value: pricing.weekdayPriceLine,
              isSelected: isSelected,
            ),
            const SizedBox(height: 3),
            _PricingPriceLine(
              label: 'Weekend',
              value: pricing.weekendPriceLine,
              isSelected: isSelected,
            ),
            const SizedBox(height: 5),
            Text(
              'Annulation : ${pricing.cancellationLabel}',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: isSelected
                    ? AppColors.white.withValues(alpha: 0.82)
                    : AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PricingPriceLine extends StatelessWidget {
  final String label;
  final String value;
  final bool isSelected;

  const _PricingPriceLine({
    required this.label,
    required this.value,
    required this.isSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: 50,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 10,
              color: isSelected
                  ? AppColors.white.withValues(alpha: 0.72)
                  : AppColors.textSecondary,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: isSelected ? AppColors.white : AppColors.textPrimary,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

// ── Bouton date/heure ─────────────────────────────

class _PickerButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final VoidCallback onTap;
  final bool hasError;

  const _PickerButton({
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
    this.hasError = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: hasError ? Colors.red.shade400 : AppColors.greyLight,
            width: hasError ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(icon, size: 18, color: AppColors.primary),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      fontSize: 10,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  Text(
                    value,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right,
                size: 16, color: AppColors.textSecondary),
          ],
        ),
      ),
    );
  }
}

// ── Stepper nombre de personnes ───────────────────

class _GuestStepper extends StatelessWidget {
  final int count;
  final int max;
  final ValueChanged<int> onChanged;

  const _GuestStepper({
    required this.count,
    required this.max,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.greyLight),
      ),
      child: Row(
        children: [
          const Icon(Icons.people_outline, size: 20, color: AppColors.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              '$count personne${count > 1 ? 's' : ''}',
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          _StepButton(
            icon: Icons.remove,
            enabled: count > 1,
            onTap: () => onChanged(count - 1),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              '$count',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppColors.primary,
              ),
            ),
          ),
          _StepButton(
            icon: Icons.add,
            enabled: count < max,
            onTap: () => onChanged(count + 1),
          ),
        ],
      ),
    );
  }
}

class _StepButton extends StatelessWidget {
  final IconData icon;
  final bool enabled;
  final VoidCallback onTap;

  const _StepButton(
      {required this.icon, required this.enabled, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: enabled
              ? AppColors.primary
              : AppColors.primary.withValues(alpha: 0.2),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, color: Colors.white, size: 18),
      ),
    );
  }
}

// ── Carte récapitulatif ───────────────────────────

class _SummaryCard extends StatelessWidget {
  final RoomDetail room;
  final RoomPricing pricing;
  final DateTime checkInAt;
  final int guestCount;
  final String Function(double) formatPrice;
  final double displayedPrice;
  final bool isWeekendPrice;

  const _SummaryCard({
    required this.room,
    required this.pricing,
    required this.checkInAt,
    required this.guestCount,
    required this.formatPrice,
    required this.displayedPrice,
    required this.isWeekendPrice,
  });

  @override
  Widget build(BuildContext context) {
    final dateStr = DateFormat('d MMM yyyy', 'fr_FR').format(checkInAt);
    final timeStr = DateFormat('HH:mm').format(checkInAt);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.primary.withValues(alpha: 0.04),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.primary.withValues(alpha: 0.15)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Récapitulatif',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 12),
            _SummaryRow(label: 'Chambre', value: room.name),
            _SummaryRow(label: 'Tarif', value: pricing.typeLabel),
            _SummaryRow(
              label: 'Annulation',
              value: pricing.cancellationLabel,
            ),
            _SummaryRow(label: 'Arrivée', value: '$dateStr à $timeStr'),
            _SummaryRow(
                label: 'Voyageurs',
                value: '$guestCount personne${guestCount > 1 ? 's' : ''}'),
            const Divider(height: 20, color: AppColors.greyLight),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Prix indicatif',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                Text(
                  formatPrice(displayedPrice),
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 2),
            Text(
              'Le montant final sera calculé par l\'hôte',
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final String label;
  final String value;

  const _SummaryRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
          Flexible(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
              textAlign: TextAlign.end,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Bouton confirmer ──────────────────────────────

class _ConfirmButton extends StatelessWidget {
  final bool isLoading;
  final bool enabled;
  final String? infoMessage;
  final VoidCallback onTap;

  const _ConfirmButton({
    required this.isLoading,
    required this.enabled,
    this.infoMessage,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(
          20, 12, 20, 12 + MediaQuery.of(context).padding.bottom),
      decoration: const BoxDecoration(
        color: AppColors.white,
        boxShadow: [
          BoxShadow(
            color: Color(0x14000000),
            blurRadius: 16,
            offset: Offset(0, -4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: enabled ? onTap : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                disabledBackgroundColor:
                    AppColors.primary.withValues(alpha: 0.4),
                foregroundColor: AppColors.accent,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(30),
                ),
                elevation: 0,
              ),
              child: isLoading
                  ? const SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                        color: AppColors.accent,
                        strokeWidth: 2.5,
                      ),
                    )
                  : const Text(
                      'Confirmer la commande',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.3,
                      ),
                    ),
            ),
          ),
          if (infoMessage != null) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(Icons.info_outline, size: 14, color: Colors.red.shade700),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    infoMessage!,
                    style: TextStyle(
                      color: Colors.red.shade700,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

// ── Page de succes ────────────────────────────────

class _SuccessPage extends StatelessWidget {
  final Reservation reservation;
  final VoidCallback onPay;
  final VoidCallback onOrders;
  final VoidCallback onHome;

  const _SuccessPage({
    required this.reservation,
    required this.onPay,
    required this.onOrders,
    required this.onHome,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            children: [
              const Spacer(flex: 3),
              Container(
                width: 112,
                height: 112,
                decoration: const BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Container(
                    width: 58,
                    height: 58,
                    decoration: const BoxDecoration(
                      color: AppColors.accent,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.check,
                      color: AppColors.primary,
                      size: 34,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 34),
              Text(
                reservation.status == 'APPROVED'
                    ? 'Chambre Express disponible'
                    : 'Réservation validée',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.primary,
                  fontSize: 31,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 18),
              Text(
                reservation.status == 'APPROVED'
                    ? 'Ta chambre Express est retenue pour quelques minutes. Paie maintenant pour confirmer ta réservation.'
                    : 'Ta réservation a bien été prise en compte,\nMerci de surveiller “Mes Nouvelles Commandes”',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 15,
                  height: 1.45,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 46),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed:
                      reservation.status == 'APPROVED' ? onPay : onOrders,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: AppColors.accent,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    elevation: 0,
                  ),
                  child: Text(
                    reservation.status == 'APPROVED'
                        ? 'Payer et confirmer'
                        : 'Voir Mes Nouvelles Commandes',
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 22),
              TextButton(
                onPressed: onHome,
                child: const Text(
                  'Retour à l’accueil',
                  style: TextStyle(
                    color: AppColors.primary,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const Spacer(flex: 4),
            ],
          ),
        ),
      ),
    );
  }
}
