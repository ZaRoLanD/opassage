import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:opassage/core/theme/app_theme.dart';
import 'package:opassage/core/utils/toast_service.dart';
import 'package:opassage/features/hote/presentation/providers/hote_providers.dart';
import 'package:opassage/features/hote/presentation/utils/hote_error_message.dart';
import 'package:opassage/features/hote/presentation/widgets/hote_page_header.dart';
import 'package:opassage/features/sponsorship/domain/models/sponsorship_models.dart';
import 'package:opassage/features/sponsorship/presentation/providers/sponsorship_providers.dart';
import 'package:opassage/core/widgets/payment_provider_logo.dart';
import 'package:url_launcher/url_launcher.dart';

final _fcfa = NumberFormat('#,##0', 'fr_FR');
const _months = [
  'Janvier',
  'Février',
  'Mars',
  'Avril',
  'Mai',
  'Juin',
  'Juillet',
  'Août',
  'Septembre',
  'Octobre',
  'Novembre',
  'Décembre',
];

class HoteSponsorshipPage extends ConsumerStatefulWidget {
  const HoteSponsorshipPage({super.key});

  @override
  ConsumerState<HoteSponsorshipPage> createState() =>
      _HoteSponsorshipPageState();
}

class _HoteSponsorshipPageState extends ConsumerState<HoteSponsorshipPage> {
  late DateTime _period;
  bool _showHistory = false;
  String? _roomId;
  int? _position;
  String _provider = 'WAVE';
  bool _submitting = false;

  DateTime get _currentMonth {
    final now = DateTime.now();
    return DateTime(now.year, now.month);
  }

  SponsorshipPeriod get _periodKey => SponsorshipPeriod(
        year: _period.year,
        month: _period.month,
        roomId: _roomId,
      );

  @override
  void initState() {
    super.initState();
    _period = _currentMonth;
  }

  void _changeMonth(int delta) {
    final next = DateTime(_period.year, _period.month + delta);
    final last = DateTime(_currentMonth.year, _currentMonth.month + 11);
    if (next.isBefore(_currentMonth) || next.isAfter(last)) return;
    setState(() {
      _period = next;
      _position = null;
    });
  }

  Future<void> _refresh() async {
    ref.invalidate(sponsorshipAvailabilityProvider(_periodKey));
    ref.invalidate(mySponsorshipsProvider);
    ref.invalidate(hoteRoomsProvider);
    await Future.wait([
      ref.read(sponsorshipAvailabilityProvider(_periodKey).future),
      ref.read(mySponsorshipsProvider.future),
    ]);
  }

  Future<void> _submit() async {
    final roomId = _roomId;
    final position = _position;
    if (roomId == null || position == null || _submitting) return;

    setState(() => _submitting = true);
    try {
      final result =
          await ref.read(sponsorshipRepositoryProvider).createSponsorship(
                roomId: roomId,
                position: position,
                year: _period.year,
                month: _period.month,
                provider: _provider,
              );

      ref.invalidate(sponsorshipAvailabilityProvider(_periodKey));
      ref.invalidate(mySponsorshipsProvider);
      ref.invalidate(activeSponsorshipsProvider);
      if (!mounted) return;
      setState(() {
        _position = null;
        _showHistory = true;
      });

      final paymentUrl = result.paymentUrl;
      if (paymentUrl != null && paymentUrl.isNotEmpty) {
        final launched = await launchUrl(
          Uri.parse(paymentUrl),
          mode: LaunchMode.externalApplication,
        );
        if (!launched && mounted) {
          ToastService.error(context, 'Impossible d’ouvrir le paiement.');
        }
      } else if (mounted) {
        ToastService.success(
          context,
          result.status == 'PAID' ? 'Sponsoring activé.' : 'Sponsoring créé.',
        );
      }
    } catch (error) {
      if (mounted) {
        ToastService.error(
          context,
          hoteFriendlyError(error, fallback: 'Sponsoring impossible'),
        );
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          const HotePageHeader(title: 'Sponsoring'),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
            child: SegmentedButton<bool>(
              segments: const [
                ButtonSegment(
                  value: false,
                  icon: Icon(Icons.campaign_outlined),
                  label: Text('Nouveau'),
                ),
                ButtonSegment(
                  value: true,
                  icon: Icon(Icons.history),
                  label: Text('Historique'),
                ),
              ],
              selected: {_showHistory},
              showSelectedIcon: false,
              onSelectionChanged: (selection) =>
                  setState(() => _showHistory = selection.first),
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _refresh,
              color: AppColors.primary,
              child: _showHistory
                  ? const _SponsorshipHistory()
                  : _PurchaseForm(
                      period: _period,
                      periodKey: _periodKey,
                      canGoBack: _period.isAfter(_currentMonth),
                      canGoForward: _period.isBefore(DateTime(
                        _currentMonth.year,
                        _currentMonth.month + 11,
                      )),
                      selectedRoomId: _roomId,
                      selectedPosition: _position,
                      provider: _provider,
                      submitting: _submitting,
                      onPreviousMonth: () => _changeMonth(-1),
                      onNextMonth: () => _changeMonth(1),
                      onRoomChanged: (value) => setState(() {
                        _roomId = value;
                        _position = null;
                      }),
                      onPositionChanged: (value) =>
                          setState(() => _position = value),
                      onProviderChanged: (value) =>
                          setState(() => _provider = value),
                      onSubmit: _submit,
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PurchaseForm extends ConsumerWidget {
  final DateTime period;
  final SponsorshipPeriod periodKey;
  final bool canGoBack;
  final bool canGoForward;
  final String? selectedRoomId;
  final int? selectedPosition;
  final String provider;
  final bool submitting;
  final VoidCallback onPreviousMonth;
  final VoidCallback onNextMonth;
  final ValueChanged<String?> onRoomChanged;
  final ValueChanged<int> onPositionChanged;
  final ValueChanged<String> onProviderChanged;
  final VoidCallback onSubmit;

  const _PurchaseForm({
    required this.period,
    required this.periodKey,
    required this.canGoBack,
    required this.canGoForward,
    required this.selectedRoomId,
    required this.selectedPosition,
    required this.provider,
    required this.submitting,
    required this.onPreviousMonth,
    required this.onNextMonth,
    required this.onRoomChanged,
    required this.onPositionChanged,
    required this.onProviderChanged,
    required this.onSubmit,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rooms = ref.watch(hoteRoomsProvider);
    final availability = ref.watch(sponsorshipAvailabilityProvider(periodKey));

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
      children: [
        const _SectionLabel('PÉRIODE'),
        const SizedBox(height: 8),
        Container(
          height: 52,
          decoration: BoxDecoration(
            color: AppColors.white,
            border: Border.all(color: const Color(0xFFDEDCE2)),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            children: [
              IconButton(
                tooltip: 'Mois précédent',
                onPressed: canGoBack ? onPreviousMonth : null,
                icon: const Icon(Icons.chevron_left),
              ),
              Expanded(
                child: Text(
                  '${_months[period.month - 1]} ${period.year}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w700),
                ),
              ),
              IconButton(
                tooltip: 'Mois suivant',
                onPressed: canGoForward ? onNextMonth : null,
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        const _SectionLabel('CHAMBRE'),
        const SizedBox(height: 8),
        rooms.when(
          loading: () =>
              const LinearProgressIndicator(color: AppColors.primary),
          error: (error, _) => _InlineError(
            message:
                hoteFriendlyError(error, fallback: 'Chambres indisponibles'),
            onRetry: () => ref.invalidate(hoteRoomsProvider),
          ),
          data: (items) {
            final availableRooms =
                items.where((room) => room.isAvailable).toList();
            if (availableRooms.isEmpty) {
              return const _EmptyLine('Aucune chambre active.');
            }
            return DropdownButtonFormField<String>(
              initialValue: availableRooms.any((r) => r.id == selectedRoomId)
                  ? selectedRoomId
                  : null,
              isExpanded: true,
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.bed_outlined),
                border: OutlineInputBorder(),
              ),
              hint: const Text('Sélectionner une chambre'),
              items: availableRooms
                  .map((room) => DropdownMenuItem(
                        value: room.id,
                        child: Text(
                          '${room.name} · ${room.establishmentName}',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ))
                  .toList(growable: false),
              onChanged: onRoomChanged,
            );
          },
        ),
        const SizedBox(height: 22),
        const _SectionLabel('POSITION'),
        const SizedBox(height: 8),
        if (selectedRoomId == null)
          const _EmptyLine(
            'Sélectionne une chambre pour voir les positions disponibles '
            'dans sa ville.',
          )
        else
          availability.when(
            loading: () => const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: CircularProgressIndicator(color: AppColors.primary),
              ),
            ),
            error: (error, _) => _InlineError(
              message:
                  hoteFriendlyError(error, fallback: 'Positions indisponibles'),
              onRetry: () =>
                  ref.invalidate(sponsorshipAvailabilityProvider(periodKey)),
            ),
            data: (items) => Column(
              children: items
                  .map((item) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: _PositionTile(
                          item: item,
                          selected: item.position == selectedPosition,
                          onTap: () => onPositionChanged(item.position),
                        ),
                      ))
                  .toList(growable: false),
            ),
          ),
        const SizedBox(height: 18),
        const _SectionLabel('PAIEMENT'),
        const SizedBox(height: 8),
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
          selected: {provider},
          showSelectedIcon: false,
          onSelectionChanged: (value) => onProviderChanged(value.first),
        ),
        const SizedBox(height: 24),
        SizedBox(
          height: 50,
          child: FilledButton.icon(
            onPressed: selectedRoomId != null &&
                    selectedPosition != null &&
                    !submitting
                ? onSubmit
                : null,
            style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
            icon: submitting
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: Colors.white),
                  )
                : const Icon(Icons.campaign_outlined),
            label: const Text('Sponsoriser'),
          ),
        ),
      ],
    );
  }
}

class _PositionTile extends StatelessWidget {
  final SponsorshipAvailability item;
  final bool selected;
  final VoidCallback onTap;

  const _PositionTile({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = item.available;
    return Material(
      color: selected
          ? AppColors.primary.withValues(alpha: 0.08)
          : AppColors.white,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          height: 62,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            border: Border.all(
              color: selected ? AppColors.primary : const Color(0xFFDEDCE2),
              width: selected ? 2 : 1,
            ),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 17,
                backgroundColor:
                    enabled ? AppColors.primary : const Color(0xFFE8E6EA),
                foregroundColor:
                    enabled ? Colors.white : AppColors.textSecondary,
                child: Text('${item.position}'),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Position ${item.position}',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: enabled ? null : AppColors.textSecondary,
                      ),
                    ),
                    Text(
                      'Visible à ${item.targetCity}',
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                enabled ? '${_fcfa.format(item.price)} FCFA' : 'Occupée',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: enabled ? AppColors.primary : AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SponsorshipHistory extends ConsumerWidget {
  const _SponsorshipHistory();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sponsorships = ref.watch(mySponsorshipsProvider);
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
      children: [
        sponsorships.when(
          loading: () => const Center(
            child: Padding(
              padding: EdgeInsets.all(40),
              child: CircularProgressIndicator(color: AppColors.primary),
            ),
          ),
          error: (error, _) => _InlineError(
            message:
                hoteFriendlyError(error, fallback: 'Historique indisponible'),
            onRetry: () => ref.invalidate(mySponsorshipsProvider),
          ),
          data: (items) {
            if (items.isEmpty) return const _EmptyLine('Aucun sponsoring.');
            return Column(
              children: items
                  .map((item) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _HistoryTile(item: item),
                      ))
                  .toList(growable: false),
            );
          },
        ),
      ],
    );
  }
}

class _HistoryTile extends StatelessWidget {
  final HostSponsorship item;

  const _HistoryTile({required this.item});

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (item.status) {
      'PAID' => ('Actif', const Color(0xFF16845B)),
      'PENDING' => ('En attente', const Color(0xFFB06A00)),
      'EXPIRED' => ('Expiré', const Color(0xFF77727C)),
      'REJECTED' => ('Refusé', const Color(0xFFC13E46)),
      _ => ('Annulé', const Color(0xFF77727C)),
    };
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.white,
        border: Border.all(color: const Color(0xFFDEDCE2)),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              '${item.position}',
              style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primary),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.roomName,
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 3),
                Text(
                  '${_months[item.month - 1]} ${item.year} · ${_fcfa.format(item.amount)} FCFA',
                  style: const TextStyle(
                      fontSize: 12, color: AppColors.textSecondary),
                ),
                const SizedBox(height: 2),
                Text(
                  item.scope == 'GLOBAL'
                      ? 'Visibilité nationale'
                      : 'Visible à ${item.targetCity}',
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(label,
                style: TextStyle(
                    fontSize: 11, fontWeight: FontWeight.w700, color: color)),
          ),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) => Text(
        text,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: AppColors.textSecondary,
        ),
      );
}

class _InlineError extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _InlineError({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF1F1),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            const Icon(Icons.error_outline, color: Color(0xFFC13E46)),
            const SizedBox(width: 10),
            Expanded(child: Text(message)),
            IconButton(
              tooltip: 'Réessayer',
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
      );
}

class _EmptyLine extends StatelessWidget {
  final String message;
  const _EmptyLine(this.message);

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(20),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: AppColors.white,
          border: Border.all(color: const Color(0xFFDEDCE2)),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(message,
            style: const TextStyle(color: AppColors.textSecondary)),
      );
}
