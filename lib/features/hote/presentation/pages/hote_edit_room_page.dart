import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:opassage/core/router/app_router.dart';
import 'package:opassage/core/theme/app_theme.dart';
import 'package:opassage/core/utils/toast_service.dart';
import 'package:opassage/features/hote/presentation/providers/hote_providers.dart';
import 'package:opassage/features/hote/presentation/utils/hote_error_message.dart';
import 'package:opassage/features/room/domain/models/room_detail.dart';
import 'package:opassage/features/room/presentation/providers/room_detail_provider.dart';

class HoteEditRoomPage extends ConsumerWidget {
  final String roomId;

  const HoteEditRoomPage({super.key, required this.roomId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final room = ref.watch(roomDetailProvider(roomId));

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.white,
        title: const Text(
          'Modifier la chambre',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: room.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
        error: (error, _) => _LoadError(
          message: hoteFriendlyError(
            error,
            fallback: 'Chargement de la chambre impossible',
          ),
          onRetry: () => ref.invalidate(roomDetailProvider(roomId)),
        ),
        data: (value) => _RoomEditForm(
          key: ValueKey(value.id),
          room: value,
        ),
      ),
    );
  }
}

class _RoomEditForm extends ConsumerStatefulWidget {
  final RoomDetail room;

  const _RoomEditForm({super.key, required this.room});

  @override
  ConsumerState<_RoomEditForm> createState() => _RoomEditFormState();
}

class _RoomEditFormState extends ConsumerState<_RoomEditForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _description;
  late final TextEditingController _capacity;
  late final TextEditingController _quantity;
  late final List<_PricingControllers> _pricings;
  late int _accessBeforeMinutes;
  late int _cancellationBeforeMinutes;
  late bool _isExpress;
  late bool _isAvailable;
  bool _saving = false;

  static const _accessValues = [0, 5, 10, 15, 30, 60];
  static const _cancellationValues = [0, 15, 30, 60, 120, 240];

  @override
  void initState() {
    super.initState();
    final room = widget.room;
    _name = TextEditingController(text: room.name);
    _description = TextEditingController(text: room.description ?? '');
    _capacity = TextEditingController(text: room.capacity.toString());
    _quantity = TextEditingController(text: room.quantity.toString());
    _pricings = room.sortedPricings
        .map(
          (pricing) => _PricingControllers(
            pricing: pricing,
            weekdayPrice: TextEditingController(
              text: _priceText(pricing.weekdayPrice),
            ),
            weekendPrice: TextEditingController(
              text: _priceText(pricing.weekendPrice),
            ),
          ),
        )
        .toList(growable: false);
    _accessBeforeMinutes =
        _supportedValue(room.accessBeforeMinutes, _accessValues);
    _cancellationBeforeMinutes =
        _supportedValue(room.cancellationBeforeMinutes, _cancellationValues);
    _isExpress = room.isExpress;
    _isAvailable = room.isAvailable;
  }

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    _capacity.dispose();
    _quantity.dispose();
    for (final pricing in _pricings) {
      pricing.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 40),
        children: [
          _Section(
            title: 'Informations',
            children: [
              _Field(
                controller: _name,
                label: 'Nom de la chambre',
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Le nom de la chambre est obligatoire.'
                    : null,
              ),
              const SizedBox(height: 14),
              _Field(
                controller: _description,
                label: 'Description',
                maxLines: 4,
              ),
              const SizedBox(height: 14),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _NumberField(
                      controller: _capacity,
                      label: 'Capacite',
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _NumberField(
                      controller: _quantity,
                      label: 'Nombre disponible',
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          _Section(
            title: 'Tarifs',
            children: [
              const Text(
                'Les nouveaux prix s’appliqueront uniquement aux prochaines '
                'réservations.',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 13,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 16),
              if (_pricings.isEmpty)
                const Text(
                  'Aucun tarif disponible pour cette chambre.',
                  style: TextStyle(fontWeight: FontWeight.w600),
                )
              else
                for (var index = 0; index < _pricings.length; index++) ...[
                  _PricingEditor(pricing: _pricings[index]),
                  if (index != _pricings.length - 1) const Divider(height: 28),
                ],
            ],
          ),
          const SizedBox(height: 16),
          _Section(
            title: 'Disponibilite',
            children: [
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                activeThumbColor: AppColors.primary,
                title: const Text(
                  'Chambre disponible',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  _isAvailable
                      ? 'Visible et reservable par les clients'
                      : 'Masquee temporairement des reservations',
                ),
                value: _isAvailable,
                onChanged: _saving
                    ? null
                    : (value) => setState(() => _isAvailable = value),
              ),
              const Divider(height: 24),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                activeThumbColor: AppColors.primary,
                title: const Text(
                  'Commande express',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: const Text(
                  'Autoriser une reservation avec confirmation rapide',
                ),
                value: _isExpress,
                onChanged: _saving
                    ? null
                    : (value) => setState(() => _isExpress = value),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _Section(
            title: 'Regles de reservation',
            children: [
              _MinutesDropdown(
                label: "Acces avant le debut du sejour",
                value: _accessBeforeMinutes,
                values: _accessValues,
                zeroLabel: 'Au debut de la periode',
                onChanged: (value) =>
                    setState(() => _accessBeforeMinutes = value),
              ),
              const SizedBox(height: 14),
              _MinutesDropdown(
                label: "Delai limite d'annulation",
                value: _cancellationBeforeMinutes,
                values: _cancellationValues,
                zeroLabel: "Jusqu'a l'heure d'arrivee",
                onChanged: (value) =>
                    setState(() => _cancellationBeforeMinutes = value),
              ),
            ],
          ),
          const SizedBox(height: 24),
          SizedBox(
            height: 54,
            child: ElevatedButton.icon(
              onPressed: _saving ? null : _save,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.accent,
                disabledBackgroundColor: AppColors.primary.withValues(
                  alpha: 0.65,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              icon: _saving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: AppColors.accent,
                      ),
                    )
                  : const Icon(Icons.save_outlined),
              label: Text(
                _saving ? 'Enregistrement...' : 'Enregistrer',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final capacity = int.parse(_capacity.text);
    final quantity = int.parse(_quantity.text);
    setState(() => _saving = true);

    try {
      final payload = <String, dynamic>{
        'name': _name.text.trim(),
        'description': _emptyToNull(_description.text),
        'capacity': capacity,
        'quantity': quantity,
        'isExpress': _isExpress,
        'accessBeforeMinutes': _accessBeforeMinutes,
        'cancellationBeforeMinutes': _cancellationBeforeMinutes,
      };
      if (_pricings.isNotEmpty) {
        payload['pricings'] = _pricings
            .map(
              (entry) => {
                'pricingType': entry.pricing.pricingType,
                'durationValue': entry.pricing.durationValue,
                'startTime': entry.pricing.startTime,
                'endTime': entry.pricing.endTime,
                'weekdayPrice': int.parse(entry.weekdayPrice.text),
                'weekendPrice': int.parse(entry.weekendPrice.text),
              },
            )
            .toList(growable: false);
      }

      await ref
          .read(hoteRepositoryProvider)
          .updateRoom(widget.room.id, payload);

      if (_isAvailable != widget.room.isAvailable) {
        await ref
            .read(hoteRepositoryProvider)
            .toggleRoomAvailability(widget.room.id);
      }

      ref.invalidate(roomDetailProvider(widget.room.id));
      ref.invalidate(hoteRoomsProvider);
      ref.invalidate(hoteRoomsPagerProvider);
      ref.invalidate(
        hoteEstablishmentDetailProvider(widget.room.establishmentId),
      );
      ref.invalidate(hoteEstablishmentsProvider);
      ref.invalidate(hoteEstablishmentsPagerProvider);
      ref.invalidate(hoteDashboardProvider);

      if (!mounted) return;
      ToastService.success(context, 'Chambre modifiee.');
      context.go(AppRoutes.hoteRoomDetailPath(widget.room.id));
    } catch (error) {
      if (!mounted) return;
      ToastService.error(
        context,
        hoteFriendlyError(
          error,
          fallback: 'Modification de la chambre impossible',
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  static int _supportedValue(int value, List<int> choices) {
    if (choices.contains(value)) return value;
    return choices.reduce(
      (closest, candidate) =>
          (candidate - value).abs() < (closest - value).abs()
              ? candidate
              : closest,
    );
  }

  static String? _emptyToNull(String value) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  static String _priceText(double value) {
    return value == value.roundToDouble()
        ? value.round().toString()
        : value.toStringAsFixed(2);
  }
}

class _PricingControllers {
  final RoomPricing pricing;
  final TextEditingController weekdayPrice;
  final TextEditingController weekendPrice;

  const _PricingControllers({
    required this.pricing,
    required this.weekdayPrice,
    required this.weekendPrice,
  });

  void dispose() {
    weekdayPrice.dispose();
    weekendPrice.dispose();
  }
}

class _PricingEditor extends StatelessWidget {
  final _PricingControllers pricing;

  const _PricingEditor({required this.pricing});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${pricing.pricing.typeLabel} · ${pricing.pricing.durationLabel}',
          style: const TextStyle(
            color: AppColors.primary,
            fontSize: 14,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _NumberField(
                controller: pricing.weekdayPrice,
                label: 'Semaine (FCFA)',
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _NumberField(
                controller: pricing.weekendPrice,
                label: 'Week-end (FCFA)',
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _Section extends StatelessWidget {
  final String title;
  final List<Widget> children;

  const _Section({required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.greyLight),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                color: AppColors.primary,
                fontSize: 17,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 16),
            ...children,
          ],
        ),
      ),
    );
  }
}

class _Field extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final int maxLines;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final String? Function(String?)? validator;

  const _Field({
    required this.controller,
    required this.label,
    this.maxLines = 1,
    this.keyboardType,
    this.inputFormatters,
    this.validator,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
      validator: validator,
      decoration: InputDecoration(
        labelText: label,
        alignLabelWithHint: maxLines > 1,
        filled: true,
        fillColor: AppColors.background,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(
            color: AppColors.primary,
            width: 1.5,
          ),
        ),
      ),
    );
  }
}

class _NumberField extends StatelessWidget {
  final TextEditingController controller;
  final String label;

  const _NumberField({required this.controller, required this.label});

  @override
  Widget build(BuildContext context) {
    return _Field(
      controller: controller,
      label: label,
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      validator: (value) {
        final number = int.tryParse(value ?? '');
        return number == null || number < 1 ? 'Minimum autorise : 1' : null;
      },
    );
  }
}

class _MinutesDropdown extends StatelessWidget {
  final String label;
  final int value;
  final List<int> values;
  final String zeroLabel;
  final ValueChanged<int> onChanged;

  const _MinutesDropdown({
    required this.label,
    required this.value,
    required this.values,
    required this.zeroLabel,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<int>(
      initialValue: value,
      decoration: InputDecoration(
        labelText: label,
        filled: true,
        fillColor: AppColors.background,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide.none,
        ),
      ),
      items: values
          .map(
            (minutes) => DropdownMenuItem(
              value: minutes,
              child: Text(minutes == 0 ? zeroLabel : '$minutes minutes avant'),
            ),
          )
          .toList(growable: false),
      onChanged: (next) {
        if (next != null) onChanged(next);
      },
    );
  }
}

class _LoadError extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _LoadError({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.error_outline,
              color: AppColors.primary,
              size: 42,
            ),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 18),
            ElevatedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Reessayer'),
            ),
          ],
        ),
      ),
    );
  }
}
