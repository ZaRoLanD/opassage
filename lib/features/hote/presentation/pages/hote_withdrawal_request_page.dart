import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:opassage/core/router/app_router.dart';
import 'package:opassage/core/theme/app_theme.dart';
import 'package:opassage/core/utils/image_url.dart';
import 'package:opassage/core/utils/toast_service.dart';
import 'package:opassage/features/hote/domain/models/host_models.dart';
import 'package:opassage/features/hote/presentation/providers/hote_providers.dart';
import 'package:opassage/features/hote/presentation/utils/hote_error_message.dart';
import 'package:opassage/features/hote/presentation/widgets/hote_bottom_nav_bar.dart';
import 'package:opassage/features/hote/presentation/widgets/hote_page_header.dart';

final _fcfa = NumberFormat('#,##0', 'fr_FR');

class HoteWithdrawalRequestPage extends ConsumerStatefulWidget {
  const HoteWithdrawalRequestPage({super.key});

  @override
  ConsumerState<HoteWithdrawalRequestPage> createState() =>
      _HoteWithdrawalRequestPageState();
}

class _HoteWithdrawalRequestPageState
    extends ConsumerState<HoteWithdrawalRequestPage> {
  final _amount = TextEditingController();
  final _phone = TextEditingController();
  final _holder = TextEditingController();
  final _bankName = TextEditingController();
  final _ribIban = TextEditingController();
  String? _selectedCode;
  bool _submitting = false;
  bool _locking = false;
  bool _profileHydrated = false;

  @override
  void dispose() {
    _amount.dispose();
    _phone.dispose();
    _holder.dispose();
    _bankName.dispose();
    _ribIban.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final methodsAsync = ref.watch(hoteWithdrawalMethodsProvider);
    final profileAsync = ref.watch(hoteWithdrawalProfileProvider);
    final balanceAsync = ref.watch(hoteWalletBalanceProvider);
    final available = balanceAsync.valueOrNull?.availableBalance ?? 0;

    return Scaffold(
      backgroundColor: AppColors.background,
      bottomNavigationBar: HoteBottomNavBar(
        currentIndex: 3,
        onTap: (index) {
          if (index == 2) {
            context.push(AppRoutes.hoteScanner);
            return;
          }
          if (index == 4) {
            context.go(AppRoutes.hoteProfileTab);
            return;
          }
          if (index == 1) {
            context.go(AppRoutes.hoteReservationsTab);
            return;
          }
          if (index == 3) {
            context.go(AppRoutes.hoteWalletTab);
            return;
          }
          context.go(AppRoutes.hoteHome);
        },
      ),
      body: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          const SliverToBoxAdapter(
            child: HotePageHeader(
              title: 'Demande de retrait',
              fallbackRoute: AppRoutes.hoteWalletTab,
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(24, 30, 24, 130),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                const Text(
                  'Moyens de paiement',
                  style: _sectionStyle,
                ),
                const SizedBox(height: 6),
                const Text(
                  'Je choisis comment je desire retirer mon argent',
                  style: TextStyle(
                    color: AppColors.primary,
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 26),
                methodsAsync.when(
                  loading: () => const Center(
                    child: CircularProgressIndicator(color: AppColors.primary),
                  ),
                  error: (error, _) => _ErrorBox(
                    message: hoteFriendlyError(error),
                    onRetry: () =>
                        ref.invalidate(hoteWithdrawalMethodsProvider),
                  ),
                  data: (methods) => profileAsync.when(
                    loading: () => const Center(
                      child: CircularProgressIndicator(
                        color: AppColors.primary,
                      ),
                    ),
                    error: (error, _) => _ErrorBox(
                      message: hoteFriendlyError(error),
                      onRetry: () =>
                          ref.invalidate(hoteWithdrawalProfileProvider),
                    ),
                    data: (profile) =>
                        _buildForm(methods, available, profile),
                  ),
                ),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildForm(
    List<WithdrawalMethod> methods,
    double available,
    WithdrawalProfile profile,
  ) {
    final mobileMethods =
        methods.where((method) => method.isMobileMoney).toList(growable: false);
    final bankMethods = methods
        .where((method) => method.isBankTransfer)
        .toList(growable: false);
    final selected = _selectedMethod(methods);

    if (!_profileHydrated && profile.configured) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || _profileHydrated) return;
        setState(() {
          _profileHydrated = true;
          _selectedCode = profile.provider;
          _holder.text = profile.accountHolderName ?? '';
          _phone.text = profile.phoneNumber ?? '';
          _bankName.text = profile.bankName ?? '';
          _ribIban.text = profile.ribIban ?? '';
        });
      });
    }

    if (_selectedCode == null && methods.isNotEmpty && !profile.configured) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _selectedCode == null) {
          setState(() => _selectedCode = methods.first.code);
        }
      });
    }

    if (methods.isEmpty) {
      return const _EmptyMethods();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _FamilyTile(
          icon: Icons.currency_exchange,
          title: 'Mobile Money',
          subtitle: 'Choisi l’operateur',
          selected: selected?.isMobileMoney ?? mobileMethods.isNotEmpty,
          enabled: mobileMethods.isNotEmpty && !profile.locked,
          onTap: mobileMethods.isEmpty || profile.locked
              ? null
              : () => setState(() => _selectedCode = mobileMethods.first.code),
        ),
        const SizedBox(height: 18),
        _FamilyTile(
          icon: Icons.account_balance,
          title: 'Virement bancaire',
          subtitle: 'Reversement vers compte bancaire',
          selected: selected?.isBankTransfer ?? false,
          enabled: bankMethods.isNotEmpty && !profile.locked,
          onTap: bankMethods.isEmpty || profile.locked
              ? null
              : () => setState(() => _selectedCode = bankMethods.first.code),
        ),
        const SizedBox(height: 26),
        const Text('Détails du bénéficiaire', style: _sectionStyle),
        const SizedBox(height: 18),
        if ((selected?.isMobileMoney ?? true) && mobileMethods.isNotEmpty)
          AbsorbPointer(
            absorbing: profile.locked,
            child: _MethodsGrid(
              methods: mobileMethods,
              selectedCode: _selectedCode,
              onSelected: (code) => setState(() => _selectedCode = code),
            ),
          ),
        if (selected?.isBankTransfer ?? false)
          AbsorbPointer(
            absorbing: profile.locked,
            child: _MethodsGrid(
              methods: bankMethods,
              selectedCode: _selectedCode,
              onSelected: (code) => setState(() => _selectedCode = code),
            ),
          ),
        const SizedBox(height: 22),
        _UnderlineField(
          controller: _amount,
          hint: 'Montant',
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        ),
        const SizedBox(height: 18),
        if (selected?.isBankTransfer ?? false) ...[
          _UnderlineField(
            controller: _bankName,
            hint: 'Nom de la banque',
            enabled: !profile.locked,
          ),
          const SizedBox(height: 18),
          _UnderlineField(
            controller: _ribIban,
            hint: 'RIB / IBAN',
            enabled: !profile.locked,
          ),
          const SizedBox(height: 18),
        ] else ...[
          _UnderlineField(
            controller: _phone,
            hint: 'Numéro de téléphone',
            keyboardType: TextInputType.phone,
            enabled: !profile.locked,
          ),
          const SizedBox(height: 18),
        ],
        _UnderlineField(
          controller: _holder,
          hint: 'Nom du bénéficiaire',
          enabled: !profile.locked,
        ),
        const SizedBox(height: 26),
        _LockInfoCard(
          profile: profile,
          locking: _locking,
          onLock: selected == null ? null : () => _lockProfile(selected),
          onRefresh: profile.locked ? null : _clearBeneficiary,
        ),
        const SizedBox(height: 28),
        SizedBox(
          width: double.infinity,
          height: 58,
          child: FilledButton(
            onPressed: _submitting || selected == null
                ? null
                : () => _submit(selected, available),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: AppColors.accent,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              textStyle: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w900,
              ),
            ),
            child: _submitting
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.accent,
                    ),
                  )
                : const Text('Confirmer'),
          ),
        ),
        const SizedBox(height: 12),
        Center(
          child: Text(
            'Disponible : ${_fcfa.format(available)} FCFA',
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }

  WithdrawalMethod? _selectedMethod(List<WithdrawalMethod> methods) {
    for (final method in methods) {
      if (method.code == _selectedCode) return method;
    }
    return null;
  }

  void _clearBeneficiary() {
    _phone.clear();
    _holder.clear();
    _bankName.clear();
    _ribIban.clear();
    ToastService.info(context, 'Informations réinitialisées');
  }

  Future<void> _lockProfile(WithdrawalMethod method) async {
    if (_holder.text.trim().isEmpty) {
      ToastService.error(context, 'Saisis le nom du bénéficiaire.');
      return;
    }
    if (method.isMobileMoney && _phone.text.trim().isEmpty) {
      ToastService.error(context, 'Saisis le numéro de téléphone.');
      return;
    }
    if (method.isBankTransfer &&
        (_bankName.text.trim().isEmpty || _ribIban.text.trim().isEmpty)) {
      ToastService.error(context, 'Saisis la banque et le RIB/IBAN.');
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Bloquer les informations ?'),
        content: const Text(
          'Tu ne pourras plus modifier le bénéficiaire ni le moyen de retrait '
          'pendant 30 jours.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Confirmer'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _locking = true);
    try {
      await ref.read(hoteRepositoryProvider).lockWithdrawalProfile({
        'provider': method.code,
        'accountHolderName': _holder.text.trim(),
        if (method.isMobileMoney) 'phoneNumber': _phone.text.trim(),
        if (method.isBankTransfer) 'bankName': _bankName.text.trim(),
        if (method.isBankTransfer) 'ribIban': _ribIban.text.trim(),
      });
      ref.invalidate(hoteWithdrawalProfileProvider);
      if (mounted) {
        ToastService.success(
          context,
          'Informations verrouillées pendant 30 jours.',
        );
      }
    } catch (error) {
      if (mounted) ToastService.error(context, hoteFriendlyError(error));
    } finally {
      if (mounted) setState(() => _locking = false);
    }
  }

  Future<void> _submit(WithdrawalMethod method, double available) async {
    final amount = double.tryParse(_amount.text.trim()) ?? 0;
    if (amount <= 0) {
      ToastService.error(context, 'Saisis le montant du retrait.');
      return;
    }
    if (amount > available) {
      ToastService.error(context, 'Le montant dépasse le solde disponible.');
      return;
    }
    if (_holder.text.trim().isEmpty) {
      ToastService.error(context, 'Saisis le nom du bénéficiaire.');
      return;
    }
    if (method.isMobileMoney && _phone.text.trim().isEmpty) {
      ToastService.error(context, 'Saisis le numéro de téléphone.');
      return;
    }
    if (method.isBankTransfer &&
        (_bankName.text.trim().isEmpty || _ribIban.text.trim().isEmpty)) {
      ToastService.error(context, 'Saisis la banque et le RIB/IBAN.');
      return;
    }

    setState(() => _submitting = true);
    try {
      await ref.read(hoteRepositoryProvider).createWithdrawal({
        'amount': amount,
        'provider': method.code,
        'accountHolderName': _holder.text.trim(),
        if (method.isMobileMoney) 'phoneNumber': _phone.text.trim(),
        if (method.isBankTransfer) 'bankName': _bankName.text.trim(),
        if (method.isBankTransfer) 'ribIban': _ribIban.text.trim(),
      });
      ref.invalidate(hoteWalletBalanceProvider);
      ref.invalidate(hoteWalletTransactionsProvider);
      ref.invalidate(hoteWalletTransactionsPagerProvider);
      ref.invalidate(hoteDashboardProvider);
      if (!mounted) return;
      ToastService.success(context, 'Demande de retrait envoyée.');
      context.goBack(AppRoutes.hoteWalletTab);
    } catch (error) {
      if (mounted) {
        ToastService.error(context, hoteFriendlyError(error));
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }
}

const _sectionStyle = TextStyle(
  color: AppColors.primary,
  fontSize: 28,
  fontWeight: FontWeight.w900,
);

class _FamilyTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool selected;
  final bool enabled;
  final VoidCallback? onTap;

  const _FamilyTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = enabled ? AppColors.primary : const Color(0xFFCAC7D0);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: selected ? AppColors.primary : const Color(0xFFD6D2DC),
            width: selected ? 2 : 1.5,
          ),
        ),
        child: Row(
          children: [
            Icon(icon, color: color, size: 34),
            const SizedBox(width: 20),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: color,
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: enabled ? AppColors.textPrimary : color,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            _RadioDot(selected: selected, enabled: enabled),
          ],
        ),
      ),
    );
  }
}

class _MethodsGrid extends StatelessWidget {
  final List<WithdrawalMethod> methods;
  final String? selectedCode;
  final ValueChanged<String> onSelected;

  const _MethodsGrid({
    required this.methods,
    required this.selectedCode,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 14,
      runSpacing: 14,
      children: methods
          .map(
            (method) => _MethodChip(
              method: method,
              selected: method.code == selectedCode,
              onTap: () => onSelected(method.code),
            ),
          )
          .toList(growable: false),
    );
  }
}

class _MethodChip extends StatelessWidget {
  final WithdrawalMethod method;
  final bool selected;
  final VoidCallback onTap;

  const _MethodChip({
    required this.method,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final logoUrl = ImageUrl.resolve(method.logoUrl);
    return SizedBox(
      width: 150,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: selected ? AppColors.primary : const Color(0xFFD6D2DC),
              width: selected ? 2 : 1.5,
            ),
          ),
          child: Row(
            children: [
              _Logo(url: logoUrl, label: method.displayName),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  method.displayName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              _RadioDot(selected: selected),
            ],
          ),
        ),
      ),
    );
  }
}

class _Logo extends StatelessWidget {
  final String? url;
  final String label;

  const _Logo({required this.url, required this.label});

  @override
  Widget build(BuildContext context) {
    return CircleAvatar(
      radius: 22,
      backgroundColor: AppColors.white,
      child: ClipOval(
        child: url == null
            ? Text(
                label.isEmpty ? '?' : label.substring(0, 1).toUpperCase(),
                style: const TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w900,
                ),
              )
            : Image.network(
                url!,
                width: 44,
                height: 44,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Text(
                  label.isEmpty ? '?' : label.substring(0, 1).toUpperCase(),
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
      ),
    );
  }
}

class _RadioDot extends StatelessWidget {
  final bool selected;
  final bool enabled;

  const _RadioDot({required this.selected, this.enabled = true});

  @override
  Widget build(BuildContext context) {
    final color = enabled ? AppColors.primary : const Color(0xFFCAC7D0);
    return Icon(
      selected ? Icons.radio_button_checked : Icons.radio_button_unchecked,
      color: color,
      size: 24,
    );
  }
}

class _UnderlineField extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final bool enabled;

  const _UnderlineField({
    required this.controller,
    required this.hint,
    this.keyboardType,
    this.inputFormatters,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      enabled: enabled,
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
      style: const TextStyle(
        color: AppColors.primary,
        fontSize: 18,
        fontWeight: FontWeight.w700,
      ),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(
          color: Color(0xFFCFCBD6),
          fontSize: 20,
          fontWeight: FontWeight.w700,
        ),
        enabledBorder: const UnderlineInputBorder(
          borderSide: BorderSide(color: AppColors.primary, width: 1.5),
        ),
        focusedBorder: const UnderlineInputBorder(
          borderSide: BorderSide(color: AppColors.primary, width: 2),
        ),
      ),
    );
  }
}

class _LockInfoCard extends StatelessWidget {
  final WithdrawalProfile profile;
  final bool locking;
  final VoidCallback? onLock;
  final VoidCallback? onRefresh;

  const _LockInfoCard({
    required this.profile,
    required this.locking,
    required this.onLock,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFD6D2DC)),
      ),
      child: Column(
        children: [
          SizedBox(
            width: double.infinity,
            height: 76,
            child: FilledButton.icon(
              onPressed: profile.locked || locking ? null : onLock,
              icon: locking
                  ? const SizedBox(
                      width: 28,
                      height: 28,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Icon(
                      profile.locked ? Icons.lock_clock : Icons.lock,
                      size: 34,
                    ),
              label: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    profile.locked
                        ? 'Informations verrouillées'
                        : 'Bloquer les informations',
                  ),
                  Text(
                    profile.locked
                        ? _lockedUntilLabel(profile)
                        : 'Blocage pendant 30 jours',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.accent,
                foregroundColor: AppColors.primary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                textStyle: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            height: 76,
            child: FilledButton.icon(
              onPressed: onRefresh,
              icon: const Icon(Icons.update, size: 34),
              label: const Text('Actualiser les informations'),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.accent,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                textStyle: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _lockedUntilLabel(WithdrawalProfile profile) {
    final until = profile.lockedUntil;
    if (until == null) return 'Modification temporairement indisponible';
    final date = DateFormat('dd/MM/yyyy').format(until.toLocal());
    return 'Modifiable le $date · ${profile.remainingDays} jour(s) restant(s)';
  }
}

class _ErrorBox extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorBox({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 12),
        FilledButton(
          onPressed: onRetry,
          style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
          child: const Text('Réessayer'),
        ),
      ],
    );
  }
}

class _EmptyMethods extends StatelessWidget {
  const _EmptyMethods();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 40),
      child: Center(
        child: Text(
          'Aucun moyen de retrait actif pour le moment.',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: AppColors.textSecondary,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
