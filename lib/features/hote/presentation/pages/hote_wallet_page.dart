import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:opassage/core/theme/app_theme.dart';
import 'package:opassage/features/hote/presentation/providers/hote_providers.dart';

final _fcfa = NumberFormat('#,##0', 'fr_FR');

/// Portefeuille hôte — solde détaillé. L'historique des transactions
/// et les demandes de retrait arrivent avec le bloc « Portefeuille &
/// retraits ».
class HoteWalletPage extends ConsumerWidget {
  const HoteWalletPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final balance = ref.watch(hoteWalletBalanceProvider);

    return SafeArea(
      child: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: () async => ref.invalidate(hoteWalletBalanceProvider),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text(
              'Mon wallet',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 16),
            balance.when(
              loading: () => const Center(
                child: Padding(
                  padding: EdgeInsets.all(32),
                  child:
                      CircularProgressIndicator(color: AppColors.primary),
                ),
              ),
              error: (e, _) => Text(
                e.toString().replaceFirst('Exception: ', ''),
                style: const TextStyle(color: AppColors.textSecondary),
              ),
              data: (b) => Column(
                children: [
                  _BalanceTile(
                    label: 'Disponible',
                    hint: 'Montant que tu pourras retirer',
                    amount: b.availableBalance,
                    highlighted: true,
                  ),
                  _BalanceTile(
                    label: 'Réservé',
                    hint: 'Séjours en cours, libéré à la fin du séjour',
                    amount: b.reservedBalance,
                  ),
                  _BalanceTile(
                    label: 'Bloqué',
                    hint: 'En cours de retrait ou de vérification',
                    amount: b.lockedBalance,
                  ),
                  _BalanceTile(
                    label: 'Total',
                    hint: '',
                    amount: b.totalBalance,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Row(
                children: [
                  Icon(Icons.info_outline, color: AppColors.primary),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      "L'historique des transactions et les demandes de retrait arrivent très bientôt.",
                      style: TextStyle(
                          color: AppColors.textPrimary, fontSize: 13.5),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BalanceTile extends StatelessWidget {
  final String label;
  final String hint;
  final double amount;
  final bool highlighted;

  const _BalanceTile({
    required this.label,
    required this.hint,
    required this.amount,
    this.highlighted = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: highlighted ? AppColors.primary : AppColors.white,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                    color: highlighted
                        ? AppColors.accent
                        : AppColors.textPrimary,
                  ),
                ),
                if (hint.isNotEmpty)
                  Text(
                    hint,
                    style: TextStyle(
                      fontSize: 12,
                      color: highlighted
                          ? AppColors.white.withValues(alpha: 0.8)
                          : AppColors.textSecondary,
                    ),
                  ),
              ],
            ),
          ),
          Text(
            '${_fcfa.format(amount)} FCFA',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 16,
              color: highlighted ? AppColors.accent : AppColors.primary,
            ),
          ),
        ],
      ),
    );
  }
}
