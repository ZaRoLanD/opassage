import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:opassage/core/router/app_router.dart';
import 'package:opassage/core/theme/app_theme.dart';
import 'package:opassage/core/utils/toast_service.dart';
import 'package:opassage/features/hote/domain/models/host_models.dart';
import 'package:opassage/features/hote/presentation/providers/hote_providers.dart';
import 'package:opassage/features/hote/presentation/utils/hote_error_message.dart';
import 'package:opassage/features/hote/presentation/widgets/hote_page_header.dart';

final _fcfa = NumberFormat('#,##0', 'fr_FR');

class HoteWalletPage extends ConsumerStatefulWidget {
  final VoidCallback? onBackToHome;

  const HoteWalletPage({super.key, this.onBackToHome});

  @override
  ConsumerState<HoteWalletPage> createState() => _HoteWalletPageState();
}

class _HoteWalletPageState extends ConsumerState<HoteWalletPage> {
  final _search = TextEditingController();
  bool _visible = true;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final balance = ref.watch(hoteWalletBalanceProvider);

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: () async => ref.refresh(hoteWalletBalanceProvider.future),
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(
            child: HotePageHeader(
              title: 'Mon Wallet',
              onBack: widget.onBackToHome,
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 130),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                balance.when(
                  loading: () => const _WalletCardLoading(),
                  error: (error, _) => _WalletError(
                    message: hoteFriendlyError(
                      error,
                      fallback: 'Wallet indisponible',
                    ),
                  ),
                  data: (wallet) => _WalletCard(
                    wallet: wallet,
                    visible: _visible,
                    onToggleVisibility: () =>
                        setState(() => _visible = !_visible),
                    onWithdraw: () =>
                        context.push(AppRoutes.hoteWithdrawalRequest),
                  ),
                ),
                const SizedBox(height: 28),
                const Text(
                  'Transactions recentes',
                  style: TextStyle(
                    color: AppColors.primary,
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _search,
                        decoration: InputDecoration(
                          hintText: 'Recherche',
                          filled: true,
                          fillColor: const Color(0xFFF1EFF5),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide:
                                const BorderSide(color: Color(0xFFE0DDE7)),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide:
                                const BorderSide(color: Color(0xFFE0DDE7)),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 18,
                          ),
                        ),
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                    const SizedBox(width: 12),
                    SizedBox(
                      width: 58,
                      height: 58,
                      child: OutlinedButton(
                        onPressed: () => ToastService.info(
                          context,
                          'Filtres bientot disponibles',
                        ),
                        style: OutlinedButton.styleFrom(
                          padding: EdgeInsets.zero,
                          foregroundColor: AppColors.grey,
                          side: const BorderSide(color: Color(0xFFE0DDE7)),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: const Icon(Icons.filter_alt_outlined, size: 32),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 28),
                _TransactionsList(search: _search.text),
              ]),
            ),
          ),
        ],
      ),
    );
  }
}

class _WalletCard extends StatelessWidget {
  final WalletBalance wallet;
  final bool visible;
  final VoidCallback onToggleVisibility;
  final VoidCallback onWithdraw;

  const _WalletCard({
    required this.wallet,
    required this.visible,
    required this.onToggleVisibility,
    required this.onWithdraw,
  });

  @override
  Widget build(BuildContext context) {
    final totalAmount = '${_fcfa.format(wallet.totalBalance)} FCFA';
    final availableAmount = '${_fcfa.format(wallet.availableBalance)} FCFA';

    return Container(
      padding: const EdgeInsets.fromLTRB(22, 20, 22, 18),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Compte courant',
            style: TextStyle(
              color: AppColors.white,
              fontSize: 20,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 22),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      visible ? totalAmount : '*** *** FCFA',
                      style: const TextStyle(
                        color: AppColors.accent,
                        fontSize: 32,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      visible
                          ? 'Disponible pour retrait : $availableAmount'
                          : 'Disponible pour retrait : *** *** FCFA',
                      style: const TextStyle(
                        color: AppColors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: onToggleVisibility,
                icon: Icon(
                  visible ? Icons.visibility_off_outlined : Icons.visibility,
                  color: AppColors.white,
                  size: 28,
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.only(left: 10),
                  decoration: const BoxDecoration(
                    border: Border(
                      left: BorderSide(color: AppColors.white, width: 2),
                    ),
                  ),
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _TrendLine(month: 'Avril', amount: '300 000 FCFA', trend: '+19%', up: true),
                      SizedBox(height: 4),
                      _TrendLine(month: 'Mai', amount: '250 000 FCFA', trend: '-8%', up: false),
                    ],
                  ),
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  ElevatedButton.icon(
                    onPressed: onWithdraw,
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('Demande de retrait'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.accent,
                      foregroundColor: AppColors.primary,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 9,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(6),
                      ),
                      textStyle: const TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Information retour de fond >',
                    style: TextStyle(
                      color: AppColors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TrendLine extends StatelessWidget {
  final String month;
  final String amount;
  final String trend;
  final bool up;

  const _TrendLine({
    required this.month,
    required this.amount,
    required this.trend,
    required this.up,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '$month : $amount',
          style: const TextStyle(
            color: AppColors.white,
            fontSize: 13,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(width: 6),
        Icon(
          up ? Icons.trending_up : Icons.trending_down,
          color: up ? const Color(0xFF54D86A) : const Color(0xFFE5484D),
          size: 18,
        ),
        Text(
          trend,
          style: const TextStyle(color: AppColors.white, fontSize: 10),
        ),
      ],
    );
  }
}

class _WalletCardLoading extends StatelessWidget {
  const _WalletCardLoading();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 190,
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(8),
      ),
      child: const Center(
        child: CircularProgressIndicator(color: AppColors.accent),
      ),
    );
  }
}

class _WalletError extends StatelessWidget {
  final String message;

  const _WalletError({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        message,
        style: const TextStyle(color: AppColors.textSecondary),
      ),
    );
  }
}

class _TransactionsList extends StatelessWidget {
  final String search;

  const _TransactionsList({required this.search});

  static const _items = [
    _WalletTransaction(Icons.card_giftcard_outlined, 'Avantage commercial', '+ 500 FCFA', 'Bonus Akwaba', true),
    _WalletTransaction(Icons.card_giftcard_outlined, 'Avantage commercial', '+ 1000 FCFA', 'Ristourne Realisation', true),
    _WalletTransaction(Icons.card_giftcard_outlined, 'Avantage commercial', '+ 10 000 FCFA', "Parrainage O'Passage", true),
    _WalletTransaction(Icons.money_outlined, 'Demande de retrait', '- 100 000 FCFA', 'Retrait de Fond', false),
    _WalletTransaction(Icons.currency_exchange, 'Retour de fond', '- 25 000 FCFA', "Reversement O'Passage", false),
    _WalletTransaction(Icons.cancel_presentation_outlined, 'Annulations', '- 10 000 FCFA', 'Annulation de reservation', false),
    _WalletTransaction(Icons.inventory_2_outlined, 'Paiement reservation', '+ 10 000 FCFA', 'Confirmation commande', true),
  ];

  @override
  Widget build(BuildContext context) {
    final query = search.trim().toLowerCase();
    final items = query.isEmpty
        ? _items
        : _items
            .where((item) =>
                item.title.toLowerCase().contains(query) ||
                item.subtitle.toLowerCase().contains(query))
            .toList(growable: false);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F0F4),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFDDD9E3)),
      ),
      child: Column(
        children: [
          if (items.isEmpty)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'Aucune transaction trouvee.',
                style: TextStyle(color: AppColors.textSecondary),
              ),
            )
          else
            for (var index = 0; index < items.length; index++) ...[
              _TransactionTile(item: items[index]),
              if (index != items.length - 1)
                const Divider(height: 26, color: Color(0xFFD7D3DD)),
            ],
        ],
      ),
    );
  }
}

class _WalletTransaction {
  final IconData icon;
  final String title;
  final String amount;
  final String subtitle;
  final bool positive;

  const _WalletTransaction(
    this.icon,
    this.title,
    this.amount,
    this.subtitle,
    this.positive,
  );
}

class _TransactionTile extends StatelessWidget {
  final _WalletTransaction item;

  const _TransactionTile({required this.item});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: 52,
          child: Icon(item.icon, color: AppColors.primary, size: 34),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            item.title,
            style: const TextStyle(
              color: AppColors.primary,
              fontSize: 13,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              item.amount,
              style: const TextStyle(
                color: AppColors.primary,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              item.subtitle,
              style: const TextStyle(
                color: AppColors.primary,
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        const SizedBox(width: 4),
        const Icon(Icons.chevron_right, color: AppColors.primary),
      ],
    );
  }
}
