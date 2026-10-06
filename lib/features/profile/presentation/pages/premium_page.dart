import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:opassage/core/api/dio_provider.dart';
import 'package:opassage/core/theme/app_theme.dart';
import 'package:opassage/features/profile/premium_subscriptions_provider.dart';
import 'package:url_launcher/url_launcher.dart';

class PremiumPage extends ConsumerStatefulWidget {
  const PremiumPage({super.key});

  @override
  ConsumerState<PremiumPage> createState() => _PremiumPageState();
}

class _PremiumPageState extends ConsumerState<PremiumPage>
    with WidgetsBindingObserver {
  List<Map<String, dynamic>> _plans = [];
  List<Map<String, dynamic>> _subscriptions = [];
  bool _loading = true;
  bool _paying = false;
  bool _showAllHistory = false;
  String? _error;
  Timer? _poller;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    Future.microtask(_load);
  }

  @override
  void dispose() {
    _poller?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _load();
  }

  List<Map<String, dynamic>> _items(dynamic response) {
    final data = response is Map ? response['data'] : null;
    if (data is! List) return [];
    return data
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  Future<void> _load() async {
    try {
      final dio = ref.read(dioProvider);
      final userId = ref.read(sessionManagerProvider).currentUser?.id ?? '';
      final responses = await Future.wait<Object>([
        dio.get('/premium/plans'),
        ref.refresh(premiumSubscriptionsProvider(userId).future),
      ]);
      if (!mounted) return;
      setState(() {
        _plans = _items((responses[0] as Response<dynamic>).data);
        _subscriptions = responses[1] as List<Map<String, dynamic>>;
        _loading = false;
        _error = null;
      });
      _poller?.cancel();
      _poller = _subscriptions.any((s) => s['status'] == 'PENDING')
          ? Timer.periodic(const Duration(seconds: 5), (_) => _load())
          : null;
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = _message(error);
      });
    }
  }

  String _message(Object error) {
    if (error is StateError) return error.message.toString();
    if (error is DioException && error.response?.data is Map) {
      final message = (error.response!.data as Map)['message'];
      if (message is String && message.isNotEmpty) return message;
    }
    return 'Impossible de charger Premium. Réessaie dans un instant.';
  }

  List<Map<String, dynamic>> _pastSubscriptions() {
    final now = DateTime.now();
    final history = _subscriptions.where((subscription) {
      if (subscription['status'] != 'ACTIVE' ||
          subscription['currentlyActive'] == true) {
        return false;
      }
      final endsAt =
          DateTime.tryParse(subscription['endsAt']?.toString() ?? '');
      return endsAt != null && !endsAt.isAfter(now);
    }).toList();
    history.sort((first, second) {
      final firstEnd = DateTime.parse(first['endsAt'].toString());
      final secondEnd = DateTime.parse(second['endsAt'].toString());
      return secondEnd.compareTo(firstEnd);
    });
    return history;
  }

  Widget _historyCard(
    Map<String, dynamic> subscription,
    NumberFormat money,
    bool compact,
  ) {
    final startsAt =
        DateTime.tryParse(subscription['startsAt']?.toString() ?? '');
    final endsAt = DateTime.tryParse(subscription['endsAt']?.toString() ?? '');
    final amount = num.tryParse(subscription['pricePaid']?.toString() ?? '');
    final duration = subscription['durationDays'];
    final provider = subscription['provider']?.toString();
    final date = DateFormat('dd/MM/yyyy');
    final details = <String>[
      if (amount != null) '${money.format(amount)} FCFA payés',
      if (duration != null) '$duration jours',
      if (provider == 'WAVE') 'Wave',
      if (provider == 'DJAMO') 'Djamo',
    ];

    return Card(
      child: Padding(
        padding: EdgeInsets.all(compact ? 12 : 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              subscription['planName']?.toString() ?? 'Formule Premium',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            const Text('Terminé',
                style: TextStyle(color: AppColors.textSecondary)),
            const SizedBox(height: 8),
            if (startsAt != null && endsAt != null)
              Text('Du ${date.format(startsAt)} au ${date.format(endsAt)}')
            else if (endsAt != null)
              Text('Terminé le ${date.format(endsAt)}'),
            if (details.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(details.join(' · ')),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _purchase(String planId, String provider) async {
    if (_paying) return;
    setState(() => _paying = true);
    try {
      final response = await ref.read(dioProvider).post('/premium/purchase',
          data: {'planId': planId, 'provider': provider});
      final body = response.data;
      final item = body is Map ? body['data'] : null;
      final url = item is Map ? item['paymentUrl']?.toString() : null;
      if (url == null ||
          url.isEmpty ||
          !await launchUrl(Uri.parse(url),
              mode: LaunchMode.externalApplication)) {
        throw StateError('Lien de paiement indisponible');
      }
      await _load();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(_message(error))));
      }
    } finally {
      if (mounted) setState(() => _paying = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isPremium = ref.watch(isOpasseurPremiumProvider);
    final compact = MediaQuery.sizeOf(context).width < 360;
    final active = _subscriptions.where((s) => s['currentlyActive'] == true);
    final history = _pastSubscriptions();
    final until = active.isEmpty
        ? null
        : DateTime.tryParse(active.first['endsAt']?.toString() ?? '');
    final money = NumberFormat.decimalPattern('fr');

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: isPremium ? AppColors.accent : null,
        foregroundColor: isPremium ? AppColors.primary : null,
        title: const Text(
          'O’Passeur Premium',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          IconButton(
            tooltip: 'Actualiser',
            onPressed: _load,
            icon: const Icon(Icons.refresh),
          )
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: EdgeInsets.all(compact ? 12 : 20),
                children: [
                  Card(
                      child: Padding(
                    padding: EdgeInsets.all(compact ? 14 : 18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                            active.isEmpty
                                ? 'Découvre Premium'
                                : 'Premium actif',
                            style: const TextStyle(
                                fontSize: 22, fontWeight: FontWeight.w800)),
                        const SizedBox(height: 8),
                        Text(until == null
                            ? 'Réserve une chambre Express et paie directement, sans attendre la validation de l’hôtelier.'
                            : 'Valable jusqu’au ${DateFormat('dd/MM/yyyy à HH:mm').format(until)}.'),
                      ],
                    ),
                  )),
                  if (_error != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Text(_error!,
                          style: const TextStyle(color: Colors.red)),
                    ),
                  const SizedBox(height: 20),
                  const Text('Formules disponibles',
                      style:
                          TextStyle(fontSize: 19, fontWeight: FontWeight.w700)),
                  if (_plans.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 20),
                      child: Text('Aucune formule n’est encore disponible.'),
                    ),
                  for (final plan in _plans)
                    Card(
                        child: Padding(
                      padding: EdgeInsets.all(compact ? 12 : 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(plan['name']?.toString() ?? 'Premium',
                              style: const TextStyle(
                                  fontSize: 18, fontWeight: FontWeight.w700)),
                          const SizedBox(height: 6),
                          Text(
                              '${plan['durationDays']} jours · ${money.format(num.tryParse(plan['price']?.toString() ?? '') ?? 0)} FCFA'),
                          const SizedBox(height: 12),
                          if (compact)
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                FilledButton(
                                  onPressed: _paying
                                      ? null
                                      : () => _purchase(
                                          plan['id'].toString(), 'WAVE'),
                                  child: const Text('Payer avec Wave'),
                                ),
                                const SizedBox(height: 8),
                                OutlinedButton(
                                  onPressed: _paying
                                      ? null
                                      : () => _purchase(
                                          plan['id'].toString(), 'DJAMO'),
                                  child: const Text('Payer avec Djamo'),
                                ),
                              ],
                            )
                          else
                            Wrap(spacing: 8, runSpacing: 8, children: [
                              FilledButton(
                                onPressed: _paying
                                    ? null
                                    : () => _purchase(
                                        plan['id'].toString(), 'WAVE'),
                                child: const Text('Payer avec Wave'),
                              ),
                              OutlinedButton(
                                onPressed: _paying
                                    ? null
                                    : () => _purchase(
                                        plan['id'].toString(), 'DJAMO'),
                                child: const Text('Payer avec Djamo'),
                              ),
                            ]),
                        ],
                      ),
                    )),
                  if (_subscriptions.any((s) => s['status'] == 'PENDING'))
                    const Padding(
                      padding: EdgeInsets.only(top: 16),
                      child: Text(
                          'Paiement en attente de confirmation. Le statut s’actualise automatiquement.'),
                    ),
                  const SizedBox(height: 24),
                  const Text('Historique des abonnements',
                      style:
                          TextStyle(fontSize: 19, fontWeight: FontWeight.w700)),
                  if (history.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 16),
                      child: Text('Aucun ancien abonnement pour le moment.'),
                    ),
                  for (final subscription
                      in history.take(_showAllHistory ? history.length : 3))
                    _historyCard(subscription, money, compact),
                  if (history.length > 3)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton(
                        onPressed: () =>
                            setState(() => _showAllHistory = !_showAllHistory),
                        child: Text(_showAllHistory
                            ? 'Voir moins'
                            : 'Voir tout l’historique (${history.length})'),
                      ),
                    ),
                ],
              ),
            ),
    );
  }
}
