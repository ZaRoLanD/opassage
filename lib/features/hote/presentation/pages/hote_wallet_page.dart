import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:opassage/core/router/app_router.dart';
import 'package:opassage/core/theme/app_theme.dart';
import 'package:opassage/features/hote/domain/models/host_models.dart';
import 'package:opassage/features/hote/presentation/providers/hote_providers.dart';
import 'package:opassage/features/hote/presentation/utils/hote_error_message.dart';
import 'package:opassage/features/hote/presentation/widgets/hote_page_header.dart';

final _fcfa = NumberFormat('#,##0', 'fr_FR');
final _txDateFormat = DateFormat('d MMM yyyy', 'fr_FR');

const _filterLabels = {
  'ALL': 'Toutes',
  'CONFIRMED': 'Confirmées',
  'REFUNDED': 'Remboursées',
  'WITHDRAWAL': 'Demande de retrait',
};

bool _matchesFilter(WalletTransaction t, String filter) => switch (filter) {
      'CONFIRMED' => t.transactionType == 'DEPOSIT_LOCKED',
      'REFUNDED' => t.transactionType == 'REFUND',
      'WITHDRAWAL' => t.transactionType == 'WITHDRAWAL_PENDING' ||
          t.transactionType == 'WITHDRAWAL',
      _ => true,
    };

class _TransactionDisplay {
  final IconData icon;
  final String label;
  final int sign; // 1 = crédit, -1 = débit, 0 = neutre

  const _TransactionDisplay(this.icon, this.label, this.sign);
}

const _transactionDisplays = {
  'DEPOSIT_LOCKED': _TransactionDisplay(
      Icons.inventory_2_outlined, 'Réservation confirmée', 1),
  'DEPOSIT_RELEASED': _TransactionDisplay(
      Icons.lock_open_outlined, 'Séjour confirmé — fonds débloqués', 0),
  'WITHDRAWAL_PENDING':
      _TransactionDisplay(Icons.hourglass_empty, 'Demande de retrait', -1),
  'WITHDRAWAL': _TransactionDisplay(
      Icons.account_balance_wallet_outlined, 'Retrait effectué', -1),
  'REFUND': _TransactionDisplay(Icons.replay_outlined, 'Remboursement', -1),
  'SPONSORSHIP_DEBIT':
      _TransactionDisplay(Icons.campaign_outlined, 'Sponsoring', -1),
};

_TransactionDisplay _displayFor(String type) =>
    _transactionDisplays[type] ??
    _TransactionDisplay(Icons.swap_horiz, type, 0);

class HoteWalletPage extends ConsumerStatefulWidget {
  final VoidCallback? onBackToHome;

  const HoteWalletPage({super.key, this.onBackToHome});

  @override
  ConsumerState<HoteWalletPage> createState() => _HoteWalletPageState();
}

class _HoteWalletPageState extends ConsumerState<HoteWalletPage> {
  final _search = TextEditingController();
  final _scrollController = ScrollController();
  bool _visible = true;
  String _filter = 'ALL';

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_loadMoreNearBottom);
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_loadMoreNearBottom)
      ..dispose();
    _search.dispose();
    super.dispose();
  }

  void _loadMoreNearBottom() {
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    if (position.extentAfter < 360) {
      ref.read(hoteWalletTransactionsPagerProvider.notifier).loadMore();
    }
  }

  Future<void> _openFilterSheet() async {
    final selected = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _FilterSheet(current: _filter),
    );
    if (selected != null && mounted) setState(() => _filter = selected);
  }

  @override
  Widget build(BuildContext context) {
    final balance = ref.watch(hoteWalletBalanceProvider);

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: () async => Future.wait([
        ref.refresh(hoteWalletBalanceProvider.future),
        ref.refresh(hoteWalletTransactionsPagerProvider.future),
      ]),
      child: CustomScrollView(
        controller: _scrollController,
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
                        onPressed: _openFilterSheet,
                        style: OutlinedButton.styleFrom(
                          padding: EdgeInsets.zero,
                          foregroundColor: _filter == 'ALL'
                              ? AppColors.grey
                              : AppColors.primary,
                          side: BorderSide(
                            color: _filter == 'ALL'
                                ? const Color(0xFFE0DDE7)
                                : AppColors.primary,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: const Icon(Icons.filter_alt_outlined, size: 32),
                      ),
                    ),
                  ],
                ),
                if (_filter != 'ALL') ...[
                  const SizedBox(height: 10),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Chip(
                      label: Text(_filterLabels[_filter]!),
                      backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                      labelStyle: const TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                      deleteIcon: const Icon(Icons.close, size: 16),
                      onDeleted: () => setState(() => _filter = 'ALL'),
                    ),
                  ),
                ],
                const SizedBox(height: 28),
                _TransactionsList(search: _search.text, filter: _filter),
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
              if (wallet.monthlyTrendPct != null)
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.only(left: 10),
                    decoration: const BoxDecoration(
                      border: Border(
                        left: BorderSide(color: AppColors.white, width: 2),
                      ),
                    ),
                    child: _TrendLine(
                      amount: totalAmount,
                      trendPct: wallet.monthlyTrendPct!,
                    ),
                  ),
                )
              else
                const Spacer(),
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
  final String amount;
  final int trendPct;

  const _TrendLine({
    required this.amount,
    required this.trendPct,
  });

  @override
  Widget build(BuildContext context) {
    final up = trendPct >= 0;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(
          child: Text(
            amount,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.white,
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        const SizedBox(width: 6),
        Icon(
          up ? Icons.trending_up : Icons.trending_down,
          color: up ? const Color(0xFF54D86A) : const Color(0xFFE5484D),
          size: 18,
        ),
        Flexible(
          child: Text(
            '${up ? '+' : ''}$trendPct% vs la même période le mois dernier',
            style: const TextStyle(color: AppColors.white, fontSize: 10),
          ),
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

class _TransactionsList extends ConsumerWidget {
  final String search;
  final String filter;

  const _TransactionsList({required this.search, required this.filter});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final transactionsAsync = ref.watch(hoteWalletTransactionsPagerProvider);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F0F4),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFDDD9E3)),
      ),
      child: transactionsAsync.when(
        loading: () => const Padding(
          padding: EdgeInsets.all(24),
          child: Center(
              child: CircularProgressIndicator(color: AppColors.primary)),
        ),
        error: (error, _) => Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Text(
                hoteFriendlyError(error,
                    fallback: 'Transactions indisponibles'),
                style: const TextStyle(color: AppColors.textSecondary),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: () =>
                    ref.invalidate(hoteWalletTransactionsPagerProvider),
                child: const Text('Reessayer'),
              ),
            ],
          ),
        ),
        data: (page) {
          final query = search.trim().toLowerCase();
          final items = page.items.where((t) {
            if (!_matchesFilter(t, filter)) return false;
            if (query.isEmpty) return true;
            return (t.description?.toLowerCase().contains(query) ?? false) ||
                (t.reference?.toLowerCase().contains(query) ?? false) ||
                (t.reservationNumber?.toLowerCase().contains(query) ?? false);
          }).toList(growable: false);

          if (items.isEmpty && !page.hasMore) {
            return const Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'Aucune transaction trouvee.',
                style: TextStyle(color: AppColors.textSecondary),
              ),
            );
          }

          return Column(
            children: [
              for (var index = 0; index < items.length; index++) ...[
                _TransactionTile(item: items[index]),
                if (index != items.length - 1)
                  const Divider(height: 26, color: Color(0xFFD7D3DD)),
              ],
              if (page.hasMore ||
                  page.isLoadingMore ||
                  page.loadMoreError != null) ...[
                if (items.isNotEmpty)
                  const Divider(height: 26, color: Color(0xFFD7D3DD)),
                _WalletLoadMoreTile(
                  loading: page.isLoadingMore,
                  error: page.loadMoreError,
                  onRetry: () => ref
                      .read(hoteWalletTransactionsPagerProvider.notifier)
                      .loadMore(),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _TransactionTile extends StatelessWidget {
  final WalletTransaction item;

  const _TransactionTile({required this.item});

  @override
  Widget build(BuildContext context) {
    final display = _displayFor(item.transactionType);
    final sign = display.sign > 0
        ? '+ '
        : display.sign < 0
            ? '- '
            : '';
    final amountLabel = '$sign${_fcfa.format(item.amount.abs())} FCFA';
    final detail = item.description?.trim().isNotEmpty == true
        ? item.description!.trim()
        : item.reservationNumber ?? item.reference;
    final amountColor = display.sign > 0
        ? const Color(0xFF16845B)
        : display.sign < 0
            ? const Color(0xFFC13E46)
            : AppColors.primary;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 40,
          height: 40,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(display.icon, color: AppColors.primary, size: 22),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                display.label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.primary,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                ),
              ),
              if (detail != null && detail.isNotEmpty) ...[
                const SizedBox(height: 3),
                Text(
                  detail,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 11.5,
                    height: 1.25,
                  ),
                ),
              ],
              const SizedBox(height: 3),
              Text(
                _txDateFormat.format(item.createdAt),
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 10.5,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        SizedBox(
          width: 112,
          height: 22,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerRight,
            child: Text(
              amountLabel,
              maxLines: 1,
              style: TextStyle(
                color: amountColor,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _WalletLoadMoreTile extends StatelessWidget {
  final bool loading;
  final Object? error;
  final VoidCallback onRetry;

  const _WalletLoadMoreTile({
    required this.loading,
    required this.error,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    if (error != null) {
      return TextButton.icon(
        onPressed: onRetry,
        icon: const Icon(Icons.refresh),
        label: const Text('Charger la suite'),
      );
    }

    if (loading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 12),
        child: Center(
          child: CircularProgressIndicator(
            color: AppColors.primary,
            strokeWidth: 2.5,
          ),
        ),
      );
    }

    return TextButton(
      onPressed: onRetry,
      child: const Text('Charger la suite'),
    );
  }
}

class _FilterSheet extends StatelessWidget {
  final String current;

  const _FilterSheet({required this.current});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.fromLTRB(
        20,
        16,
        20,
        20 + MediaQuery.of(context).padding.bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: AppColors.greyLight,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const Text(
            'Filtrer les transactions',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          for (final entry in _filterLabels.entries)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(
                entry.key == current
                    ? Icons.radio_button_checked
                    : Icons.radio_button_unchecked,
                color: AppColors.primary,
              ),
              title: Text(entry.value),
              onTap: () => Navigator.of(context).pop(entry.key),
            ),
        ],
      ),
    );
  }
}
