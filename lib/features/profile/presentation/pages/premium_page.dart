import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:opassage/core/api/dio_provider.dart';
import 'package:opassage/core/theme/app_theme.dart';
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
      final responses = await Future.wait([
        dio.get('/premium/plans'),
        dio.get('/premium/my'),
      ]);
      if (!mounted) return;
      setState(() {
        _plans = _items(responses[0].data);
        _subscriptions = _items(responses[1].data);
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
    final compact = MediaQuery.sizeOf(context).width < 360;
    final active = _subscriptions.where((s) => s['currentlyActive'] == true);
    final until = active.isEmpty
        ? null
        : DateTime.tryParse(active.first['endsAt']?.toString() ?? '');
    final money = NumberFormat.decimalPattern('fr');

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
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
                ],
              ),
            ),
    );
  }
}
