import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:opassage/core/api/api_exception.dart';
import 'package:opassage/core/router/app_router.dart';
import 'package:opassage/core/theme/app_theme.dart';
import 'package:opassage/core/widgets/detail_back_handler.dart';
import 'package:opassage/core/widgets/opasseur_header_surface.dart';
import 'package:opassage/features/promocodes/domain/models/promo_code.dart';
import 'package:opassage/features/promocodes/domain/models/promo_code_usage.dart';
import 'package:opassage/features/promocodes/presentation/providers/promo_code_providers.dart';

double _pageHorizontalPadding(BuildContext context) =>
    MediaQuery.sizeOf(context).width < 360 ? 12 : 20;

class PromoCodesPage extends ConsumerStatefulWidget {
  const PromoCodesPage({super.key});

  @override
  ConsumerState<PromoCodesPage> createState() => _PromoCodesPageState();
}

class _PromoCodesPageState extends ConsumerState<PromoCodesPage>
    with SingleTickerProviderStateMixin {
  static const _background = Color(0xFFF8F7FC);

  late final TabController _tabController;
  final _searchController = TextEditingController();
  final _addCodeController = TextEditingController();
  String _query = '';
  bool _isAddingCode = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    _addCodeController.dispose();
    super.dispose();
  }

  Future<void> _addCode() async {
    final code = _addCodeController.text.trim();
    if (code.isEmpty || _isAddingCode) return;

    setState(() => _isAddingCode = true);
    try {
      final promoCode =
          await ref.read(promoCodeRepositoryProvider).previewCode(code);
      if (!mounted) return;
      _addCodeController.clear();
      await _showVerificationDialog(
        title: promoCode.isUsable ? 'Code valide' : 'Code non utilisable',
        message: promoCode.isUsable
            ? '${promoCode.categoryLabel} : ${promoCode.valueLabel}\n${promoCode.detailLabel}'
            : 'Ce code existe, mais il ne peut plus etre utilise.',
        isSuccess: promoCode.isUsable,
      );
    } catch (e) {
      if (!mounted) return;
      await _showVerificationDialog(
        title: 'Verification impossible',
        message: _friendlyErrorMessage(e),
        isSuccess: false,
      );
    } finally {
      if (mounted) setState(() => _isAddingCode = false);
    }
  }

  Future<void> _showVerificationDialog({
    required String title,
    required String message,
    required bool isSuccess,
  }) async {
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Row(
          children: [
            Icon(
              isSuccess ? Icons.check_circle_outline : Icons.info_outline,
              color: isSuccess ? AppColors.primary : const Color(0xFFDC2626),
            ),
            const SizedBox(width: 10),
            Expanded(child: Text(title)),
          ],
        ),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  String _friendlyErrorMessage(Object error) {
    if (error is DioException && error.error is ApiException) {
      return _messageFromStatus(error.error as ApiException);
    }
    if (error is DioException) {
      final apiError = error.error;
      if (apiError is ApiException) return _messageFromStatus(apiError);
      return _messageFromDio(error);
    }
    if (error is ApiException) return _messageFromStatus(error);

    var message = error.toString();
    const prefixes = ['Exception: ', 'ApiException: '];
    for (final prefix in prefixes) {
      if (message.startsWith(prefix)) {
        message = message.substring(prefix.length);
      }
    }
    final apiMatch =
        RegExp(r'ApiException\((\d+)\):\s*(.*)').firstMatch(message);
    if (apiMatch != null) {
      final status = int.tryParse(apiMatch.group(1) ?? '');
      final detail = apiMatch.group(2)?.trim();
      return _messageFromStatus(ApiException(
        statusCode: status,
        message: detail == null || detail.isEmpty ? 'Erreur' : detail,
      ));
    }
    if (message.contains('DioException') || message.contains('bad response')) {
      return 'Le code promo ou coupon est invalide, expire ou non applicable.';
    }
    return message.isEmpty
        ? 'Verification impossible pour le moment.'
        : message;
  }

  String _messageFromDio(DioException error) {
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return 'La connexion prend trop de temps. Verifie ton reseau puis reessaie.';
      case DioExceptionType.connectionError:
        return 'Impossible de joindre le serveur. Verifie ta connexion internet.';
      case DioExceptionType.badResponse:
        return _messageFromStatus(ApiException(
          statusCode: error.response?.statusCode,
          message: error.message ?? 'Erreur serveur',
        ));
      case DioExceptionType.badCertificate:
        return 'La connexion securisee au serveur a echoue.';
      case DioExceptionType.cancel:
        return 'La verification a ete annulee.';
      case DioExceptionType.unknown:
        return 'Une erreur reseau est survenue. Reessaie dans un instant.';
    }
  }

  String _messageFromStatus(ApiException error) {
    final backendMessage = error.message.trim();
    if (backendMessage.isNotEmpty &&
        !backendMessage.contains('ApiException') &&
        backendMessage.toLowerCase() != 'null') {
      return backendMessage;
    }
    switch (error.statusCode) {
      case 400:
        return 'Ce code promo ou coupon est invalide.';
      case 401:
        return 'Ta session a expire. Reconnecte-toi pour continuer.';
      case 403:
        return 'Ce code ne peut pas etre utilise avec ton compte.';
      case 404:
        return 'Code promo ou coupon introuvable.';
      case 409:
        return 'Ce code ne peut plus etre utilise.';
      case 422:
        return 'Ce code ne respecte pas les conditions d\'utilisation.';
      default:
        if (error.isServerError) {
          return 'Le serveur est momentanement indisponible. Reessaie plus tard.';
        }
        return 'Impossible de verifier ce code pour le moment.';
    }
  }

  bool _matchesQuery(String value) =>
      _query.isEmpty || value.toLowerCase().contains(_query);

  @override
  Widget build(BuildContext context) {
    return DetailBackHandler(
      fallbackRoute: AppRoutes.profile,
      child: Scaffold(
        backgroundColor: _background,
        body: SafeArea(
          child: Column(
            children: [
              OpasseurHeaderSurface(
                topSpacing: 24,
                bottomSpacing: 18,
                child: _PromoCodesHeader(
                  onBack: () => context.goBack(AppRoutes.profile),
                ),
              ),
              _SearchRow(
                controller: _searchController,
                onChanged: (value) =>
                    setState(() => _query = value.trim().toLowerCase()),
              ),
              const SizedBox(height: 16),
              _TabsBar(controller: _tabController),
              const SizedBox(height: 4),
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    _ActiveTab(
                      addCodeController: _addCodeController,
                      isAddingCode: _isAddingCode,
                      onAddCode: _addCode,
                      matchesQuery: _matchesQuery,
                    ),
                    _UsedTab(matchesQuery: _matchesQuery),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Onglet "En cours" ──────────────────────────────

class _ActiveTab extends ConsumerWidget {
  final TextEditingController addCodeController;
  final bool isAddingCode;
  final VoidCallback onAddCode;
  final bool Function(String) matchesQuery;

  const _ActiveTab({
    required this.addCodeController,
    required this.isAddingCode,
    required this.onAddCode,
    required this.matchesQuery,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final promoCodesAsync = ref.watch(myPromoCodesProvider);

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: () async {
        ref.invalidate(myPromoCodesProvider);
        await ref.read(myPromoCodesProvider.future);
      },
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          const SliverToBoxAdapter(child: SizedBox(height: 14)),
          SliverToBoxAdapter(
            child: _AddCodeRow(
              controller: addCodeController,
              isLoading: isAddingCode,
              onAdd: onAddCode,
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 18)),
          promoCodesAsync.when(
            loading: () => const _SliverLoading(),
            error: (_, __) => _SliverMessage(
              icon: Icons.cloud_off_outlined,
              title: 'Indisponible',
              subtitle: 'Impossible de charger vos codes promo.',
              onRetry: () => ref.invalidate(myPromoCodesProvider),
            ),
            data: (codes) {
              final usable = codes
                  .where((c) => c.isUsable && matchesQuery(c.code))
                  .toList(growable: false);

              if (usable.isEmpty) {
                return const _SliverMessage(
                  icon: Icons.confirmation_number_outlined,
                  title: 'Aucun code en cours',
                  subtitle: 'Tes codes promo et privilèges utilisables '
                      'apparaîtront ici.',
                );
              }

              return SliverPadding(
                padding: EdgeInsets.symmetric(
                  horizontal: _pageHorizontalPadding(context),
                ),
                sliver: SliverList.separated(
                  itemCount: usable.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 16),
                  itemBuilder: (_, index) =>
                      _ActivePromoCard(promoCode: usable[index]),
                ),
              );
            },
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 40)),
        ],
      ),
    );
  }
}

// ── Onglet "Utilisés" ──────────────────────────────

class _UsedTab extends ConsumerWidget {
  final bool Function(String) matchesQuery;

  const _UsedTab({required this.matchesQuery});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final historyAsync = ref.watch(myPromoCodeHistoryProvider);
    final promoCodesAsync = ref.watch(myPromoCodesProvider);

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: () async {
        ref.invalidate(myPromoCodeHistoryProvider);
        ref.invalidate(myPromoCodesProvider);
        await ref.read(myPromoCodeHistoryProvider.future);
      },
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          const SliverToBoxAdapter(child: SizedBox(height: 14)),
          historyAsync.when(
            loading: () => const _SliverLoading(),
            error: (_, __) => _SliverMessage(
              icon: Icons.cloud_off_outlined,
              title: 'Indisponible',
              subtitle: 'Impossible de charger l\'historique.',
              onRetry: () => ref.invalidate(myPromoCodeHistoryProvider),
            ),
            data: (usages) {
              final filtered = usages
                  .where((u) => matchesQuery(u.promoCode))
                  .toList(growable: false);

              // Codes expirés ou épuisés, sans double-comptage avec
              // l'historique (un code épuisé a déjà ses usages listés).
              final expiredCodes = promoCodesAsync.value
                      ?.where((c) =>
                          !c.isUsable &&
                          matchesQuery(c.code) &&
                          !usages.any((u) => u.promoCode == c.code))
                      .toList(growable: false) ??
                  const <PromoCode>[];

              if (filtered.isEmpty && expiredCodes.isEmpty) {
                return const _SliverMessage(
                  icon: Icons.history,
                  title: 'Aucune utilisation',
                  subtitle: 'Les codes que tu utilises lors de tes '
                      'réservations apparaîtront ici.',
                );
              }

              return SliverPadding(
                padding: EdgeInsets.symmetric(
                  horizontal: _pageHorizontalPadding(context),
                ),
                sliver: SliverList.list(
                  children: [
                    for (final usage in filtered) ...[
                      _UsageCard(usage: usage),
                      const SizedBox(height: 14),
                    ],
                    if (expiredCodes.isNotEmpty) ...[
                      const Padding(
                        padding: EdgeInsets.only(top: 8, bottom: 12),
                        child: Text(
                          'Expirés ou épuisés',
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      for (final code in expiredCodes) ...[
                        _ExpiredPromoCard(promoCode: code),
                        const SizedBox(height: 14),
                      ],
                    ],
                  ],
                ),
              );
            },
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 40)),
        ],
      ),
    );
  }
}

// ── Header ─────────────────────────────────────────

class _PromoCodesHeader extends StatelessWidget {
  final VoidCallback onBack;

  const _PromoCodesHeader({required this.onBack});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: _pageHorizontalPadding(context),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 48,
            height: 48,
            child: OutlinedButton(
              onPressed: onBack,
              style: OutlinedButton.styleFrom(
                padding: EdgeInsets.zero,
                side: const BorderSide(color: AppColors.primary, width: 2),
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
          Expanded(
            child: Text(
              'Codes Promos & Privilèges',
              style: TextStyle(
                color: AppColors.primary,
                fontSize: MediaQuery.sizeOf(context).width < 360 ? 21 : 24,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Barre d'onglets ────────────────────────────────

class _TabsBar extends StatelessWidget {
  final TabController controller;

  const _TabsBar({required this.controller});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: _pageHorizontalPadding(context),
      ),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFE2DEEB)),
        ),
        child: TabBar(
          controller: controller,
          indicator: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(12),
          ),
          indicatorSize: TabBarIndicatorSize.tab,
          indicatorPadding: const EdgeInsets.all(4),
          dividerColor: Colors.transparent,
          labelColor: AppColors.accent,
          unselectedLabelColor: AppColors.primary,
          labelStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w800,
          ),
          tabs: const [
            Tab(height: 44, text: 'En cours'),
            Tab(height: 44, text: 'Utilisés'),
          ],
        ),
      ),
    );
  }
}

// ── Barre de recherche ─────────────────────────────

class _SearchRow extends StatelessWidget {
  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  const _SearchRow({
    required this.controller,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: _pageHorizontalPadding(context),
      ),
      child: Container(
        height: 48,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFE2DEEB)),
        ),
        child: Row(
          children: [
            const Icon(Icons.search, color: AppColors.primary, size: 20),
            const SizedBox(width: 8),
            Expanded(
              child: TextField(
                controller: controller,
                onChanged: onChanged,
                decoration: const InputDecoration(
                  hintText: 'Rechercher un code',
                  border: InputBorder.none,
                  isDense: true,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Ajout d'un code ────────────────────────────────

class _AddCodeRow extends StatelessWidget {
  final TextEditingController controller;
  final bool isLoading;
  final VoidCallback onAdd;

  const _AddCodeRow({
    required this.controller,
    required this.isLoading,
    required this.onAdd,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: _pageHorizontalPadding(context),
      ),
      child: Row(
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
                controller: controller,
                textCapitalization: TextCapitalization.characters,
                decoration: const InputDecoration(
                  hintText: 'Saisir un code promo',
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
              onPressed: isLoading ? null : onAdd,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.accent,
                padding: const EdgeInsets.symmetric(horizontal: 22),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                elevation: 0,
              ),
              child: isLoading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.accent,
                      ),
                    )
                  : const Text(
                      'Vérifier',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Carte code en cours ────────────────────────────

class _ActivePromoCard extends StatelessWidget {
  final PromoCode promoCode;

  const _ActivePromoCard({required this.promoCode});

  @override
  Widget build(BuildContext context) {
    final ratio = promoCode.consumptionRatio;
    final remainingUses = promoCode.remainingUses;
    final days = promoCode.daysUntilExpiry;

    return Container(
      key: const Key('active-promo-card'),
      padding: EdgeInsets.all(
        MediaQuery.sizeOf(context).width < 360 ? 16 : 20,
      ),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      promoCode.displayTitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.accent,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (promoCode.description != null &&
                        promoCode.description!.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        promoCode.description!,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: AppColors.white.withValues(alpha: 0.95),
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                    const SizedBox(height: 6),
                    Text(
                      promoCode.categoryLabel,
                      style: const TextStyle(
                        color: AppColors.accent,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      promoCode.issuedAtLabel,
                      style: TextStyle(
                        color: AppColors.white.withValues(alpha: 0.86),
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      promoCode.detailLabel,
                      style: TextStyle(
                        color: AppColors.white.withValues(alpha: 0.86),
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  promoCode.valueLabel,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.right,
                  style: const TextStyle(
                    color: AppColors.accent,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),

          // Solde restant / progression (codes FIXED)
          if (ratio != null) ...[
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: ratio,
                minHeight: 8,
                backgroundColor: AppColors.white.withValues(alpha: 0.25),
                valueColor:
                    const AlwaysStoppedAnimation<Color>(AppColors.accent),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              '${promoCode.remainingLabel} restants',
              style: TextStyle(
                color: AppColors.white.withValues(alpha: 0.9),
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],

          // Utilisations restantes (PERCENTAGE)
          if (remainingUses != null) ...[
            const SizedBox(height: 10),
            Text(
              'Encore $remainingUses utilisation${remainingUses > 1 ? 's' : ''} possible${remainingUses > 1 ? 's' : ''}',
              style: TextStyle(
                color: AppColors.white.withValues(alpha: 0.9),
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],

          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              // Bouton copie du code / coupon
              GestureDetector(
                onTap: () {
                  Clipboard.setData(ClipboardData(text: promoCode.code));
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Code copié'),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                },
                child: Container(
                  key: const Key('promo-code-copy'),
                  constraints: BoxConstraints(
                    maxWidth: MediaQuery.sizeOf(context).width - 64,
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          'Code ${promoCode.code}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w800,
                            fontSize: 13,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      const Icon(
                        Icons.copy_outlined,
                        color: AppColors.primary,
                        size: 16,
                      ),
                    ],
                  ),
                ),
              ),
              // Expiration avec urgence visuelle
              if (days != null)
                Container(
                  key: const Key('promo-expiry'),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: promoCode.isExpiringSoon
                        ? const Color(0xFFFFE0B2)
                        : AppColors.white.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    days <= 0
                        ? "Expire aujourd'hui"
                        : 'Expire dans $days jour${days > 1 ? 's' : ''}',
                    style: TextStyle(
                      color: promoCode.isExpiringSoon
                          ? const Color(0xFFB45309)
                          : AppColors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

// ── Carte utilisation (historique) ─────────────────

class _UsageCard extends StatelessWidget {
  final PromoCodeUsage usage;

  const _UsageCard({required this.usage});

  @override
  Widget build(BuildContext context) {
    final usedLabel = usage.usedAt != null
        ? DateFormat('dd MMMM yyyy', 'fr_FR').format(usage.usedAt!)
        : null;

    return Container(
      key: const Key('promo-usage-card'),
      padding: EdgeInsets.all(
        MediaQuery.sizeOf(context).width < 360 ? 14 : 18,
      ),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFECE9F4)),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.08),
              shape: BoxShape.circle,
            ),
            child: Icon(
              usage.isRefunded
                  ? Icons.replay_circle_filled_outlined
                  : Icons.check_circle_outline,
              color: AppColors.primary,
              size: 24,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  usage.promoCode,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  [
                    if (usage.reservationNumber != null)
                      'Réservation ${usage.reservationNumber}',
                    if (usedLabel != null) usedLabel,
                  ].join(' • '),
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (usage.isRefunded) ...[
                  const SizedBox(height: 4),
                  Text(
                    'Remboursé le ${DateFormat('dd/MM/yyyy').format(usage.refundedAt!)}',
                    style: const TextStyle(
                      color: Color(0xFF185B8F),
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              '-${usage.amountLabel}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.right,
              style: const TextStyle(
                color: AppColors.primary,
                fontSize: 15,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Carte code expiré / épuisé ─────────────────────

class _ExpiredPromoCard extends StatelessWidget {
  final PromoCode promoCode;

  const _ExpiredPromoCard({required this.promoCode});

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('expired-promo-card'),
      padding: EdgeInsets.all(
        MediaQuery.sizeOf(context).width < 360 ? 14 : 18,
      ),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFECE9F4)),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.greyLight.withValues(alpha: 0.5),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.timer_off_outlined,
              color: AppColors.grey,
              size: 24,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  promoCode.displayTitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  promoCode.categoryLabel,
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  promoCode.issuedAtLabel,
                  style: const TextStyle(
                    color: AppColors.grey,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  promoCode.isExpired ? 'Expire' : 'Epuise',
                  style: const TextStyle(
                    color: AppColors.grey,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              promoCode.valueLabel,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.right,
              style: const TextStyle(
                color: AppColors.grey,
                fontSize: 14,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── États chargement / vide / erreur ───────────────

class _SliverLoading extends StatelessWidget {
  const _SliverLoading();

  @override
  Widget build(BuildContext context) {
    return const SliverToBoxAdapter(
      child: Padding(
        padding: EdgeInsets.only(top: 60),
        child: Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
      ),
    );
  }
}

class _SliverMessage extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onRetry;

  const _SliverMessage({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(32, 60, 32, 0),
        child: Column(
          children: [
            Icon(icon, color: AppColors.primary, size: 42),
            const SizedBox(height: 14),
            Text(
              title,
              style: const TextStyle(
                color: AppColors.primary,
                fontSize: 20,
                fontWeight: FontWeight.w900,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
              textAlign: TextAlign.center,
            ),
            if (onRetry != null) ...[
              const SizedBox(height: 18),
              OutlinedButton(
                onPressed: onRetry,
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  side: const BorderSide(color: AppColors.primary),
                ),
                child: const Text('Réessayer'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
