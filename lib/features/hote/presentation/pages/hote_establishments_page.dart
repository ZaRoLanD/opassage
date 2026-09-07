import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:opassage/core/router/app_router.dart';
import 'package:opassage/core/theme/app_theme.dart';
import 'package:opassage/core/utils/image_url.dart';
import 'package:opassage/core/utils/toast_service.dart';
import 'package:opassage/core/widgets/app_network_image.dart';
import 'package:opassage/features/hote/domain/models/host_models.dart';
import 'package:opassage/features/hote/presentation/providers/hote_providers.dart';
import 'package:opassage/features/hote/presentation/utils/hote_error_message.dart';
import 'package:opassage/features/hote/presentation/widgets/hote_page_header.dart';
import 'package:opassage/features/hote/presentation/widgets/hote_swipe_delete_background.dart';

class HoteEstablishmentsPage extends ConsumerStatefulWidget {
  const HoteEstablishmentsPage({super.key});

  @override
  ConsumerState<HoteEstablishmentsPage> createState() =>
      _HoteEstablishmentsPageState();
}

class _HoteEstablishmentsPageState
    extends ConsumerState<HoteEstablishmentsPage> {
  final _scrollController = ScrollController();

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
    super.dispose();
  }

  void _loadMoreNearBottom() {
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    if (position.extentAfter < 360) {
      ref.read(hoteEstablishmentsPagerProvider.notifier).loadMore();
    }
  }

  @override
  Widget build(BuildContext context) {
    final establishments = ref.watch(hoteEstablishmentsPagerProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      floatingActionButton: FloatingActionButton(
        tooltip: 'Ajouter un établissement',
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.accent,
        onPressed: () => context.push(AppRoutes.hoteAddEstablishment),
        child: const Icon(Icons.add_home_outlined),
      ),
      body: Column(
        children: [
          const HotePageHeader(
            title: 'Mes établissements',
          ),
          Expanded(
            child: RefreshIndicator(
              color: AppColors.primary,
              onRefresh: () =>
                  ref.refresh(hoteEstablishmentsPagerProvider.future),
              child: establishments.when(
                loading: () => const Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                ),
                error: (error, _) => ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(24),
                  children: [
                    const SizedBox(height: 120),
                    Text(
                      hoteFriendlyError(
                        error,
                        fallback: 'Etablissements indisponibles',
                      ),
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: AppColors.textSecondary),
                    ),
                  ],
                ),
                data: (page) {
                  final items = page.items;
                  if (items.isEmpty) {
                    return ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(24),
                      children: [
                        const SizedBox(height: 110),
                        const Icon(
                          Icons.apartment,
                          color: AppColors.grey,
                          size: 46,
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          "Tu n'as pas encore d'etablissement.",
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 18),
                        FilledButton.icon(
                          onPressed: () =>
                              context.push(AppRoutes.hoteAddEstablishment),
                          icon: const Icon(Icons.add_home_outlined),
                          label: const Text('Ajouter un etablissement'),
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: AppColors.accent,
                          ),
                        ),
                      ],
                    );
                  }

                  return ListView.separated(
                    controller: _scrollController,
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
                    itemCount: items.length +
                        (page.hasMore ||
                                page.isLoadingMore ||
                                page.loadMoreError != null
                            ? 1
                            : 0),
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      if (index >= items.length) {
                        return _LoadMoreTile(
                          loading: page.isLoadingMore,
                          error: page.loadMoreError,
                          onRetry: () => ref
                              .read(hoteEstablishmentsPagerProvider.notifier)
                              .loadMore(),
                        );
                      }
                      return _EstablishmentCard(
                        establishment: items[index],
                      );
                    },
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LoadMoreTile extends StatelessWidget {
  final bool loading;
  final Object? error;
  final VoidCallback onRetry;

  const _LoadMoreTile({
    required this.loading,
    required this.error,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    if (error != null) {
      return Center(
        child: TextButton.icon(
          onPressed: onRetry,
          icon: const Icon(Icons.refresh),
          label: const Text('Charger la suite'),
        ),
      );
    }

    if (loading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 18),
        child: Center(
          child: CircularProgressIndicator(
            color: AppColors.primary,
            strokeWidth: 2.5,
          ),
        ),
      );
    }

    return Center(
      child: TextButton(
        onPressed: onRetry,
        child: const Text('Charger la suite'),
      ),
    );
  }
}

class _EstablishmentCard extends ConsumerWidget {
  final HostEstablishment establishment;

  const _EstablishmentCard({required this.establishment});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final photoUrl = ImageUrl.resolve(establishment.coverPhotoUrl);
    final location = [
      establishment.neighborhood,
      establishment.city,
    ].whereType<String>().where((value) => value.trim().isNotEmpty).join(', ');
    final validation = _EstablishmentValidationPresentation.fromStatus(
      establishment.validationStatus,
    );
    final validationMessage = establishment.validationStatus == 'PENDING'
        ? null
        : establishment.validationComment?.trim();

    return Dismissible(
      key: ValueKey('host-establishment-${establishment.id}'),
      direction: DismissDirection.endToStart,
      background: const SizedBox(),
      secondaryBackground: const HoteSwipeDeleteBackground(),
      confirmDismiss: (_) => _confirmAndDelete(context, ref),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 14,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(14)),
              child: photoUrl == null
                  ? Container(
                      height: 132,
                      color: AppColors.greyLight,
                      child: const Center(
                        child: Icon(
                          Icons.apartment,
                          color: AppColors.grey,
                          size: 42,
                        ),
                      ),
                    )
                  : AppNetworkImage(
                      imageUrl: photoUrl,
                      height: 132,
                      width: double.infinity,
                      fallback: Container(
                        height: 132,
                        color: AppColors.greyLight,
                      ),
                    ),
            ),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    establishment.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontSize: 17,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  if (location.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      location,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: validation.backgroundColor,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: validation.color),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(validation.icon,
                            size: 15, color: validation.color),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            validation.label,
                            style: TextStyle(
                              color: validation.color,
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (validationMessage != null &&
                      validationMessage.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: validation.backgroundColor,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: validation.color.withValues(alpha: 0.45),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            validation.messageTitle,
                            style: TextStyle(
                              color: validation.color,
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            validationMessage,
                            style: const TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 12,
                              height: 1.35,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => context.push(
                            AppRoutes.hoteEstablishmentDetail,
                            extra: establishment,
                          ),
                          icon: const Icon(Icons.edit_note, size: 18),
                          label: const Text('Gerer'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.primary,
                            side: const BorderSide(color: AppColors.primary),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: () => context.push(
                            AppRoutes.hoteAddRoom,
                            extra: establishment,
                          ),
                          icon: const Icon(Icons.add_home_outlined, size: 18),
                          label: const Text('Chambre'),
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: AppColors.accent,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<bool> _confirmAndDelete(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Supprimer cet établissement ?'),
        content: Text(
          '"${establishment.name}" sera supprimé avec ses chambres si aucune réservation n’existe.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFE53935),
              foregroundColor: AppColors.white,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );

    if (confirmed != true) return false;

    try {
      await ref
          .read(hoteRepositoryProvider)
          .deleteEstablishment(establishment.id);
      ref.invalidate(hoteEstablishmentsProvider);
      ref.invalidate(hoteEstablishmentsPagerProvider);
      ref.invalidate(hoteDashboardProvider);
      ref.invalidate(hoteRoomsProvider);
      ref.invalidate(hoteStatsProvider);
      if (context.mounted) {
        ToastService.success(context, 'Établissement supprimé.');
      }
      return true;
    } catch (error) {
      if (context.mounted) {
        ToastService.error(context, hoteFriendlyError(error));
      }
      return false;
    }
  }
}

class _EstablishmentValidationPresentation {
  final String label;
  final String messageTitle;
  final Color color;
  final Color backgroundColor;
  final IconData icon;

  const _EstablishmentValidationPresentation({
    required this.label,
    required this.messageTitle,
    required this.color,
    required this.backgroundColor,
    required this.icon,
  });

  factory _EstablishmentValidationPresentation.fromStatus(String status) {
    switch (status) {
      case 'APPROVED':
        return const _EstablishmentValidationPresentation(
          label: 'Établissement approuvé',
          messageTitle: 'Recommandation de l’équipe O’Passage',
          color: Color(0xFF218739),
          backgroundColor: Color(0xFFEAF7ED),
          icon: Icons.verified_outlined,
        );
      case 'REVISION_REQUIRED':
        return const _EstablishmentValidationPresentation(
          label: 'Corrections demandées',
          messageTitle: 'Corrections à effectuer',
          color: Color(0xFFB46900),
          backgroundColor: Color(0xFFFFF4DD),
          icon: Icons.build_circle_outlined,
        );
      case 'REJECTED':
        return const _EstablishmentValidationPresentation(
          label: 'Établissement rejeté',
          messageTitle: 'Motif du rejet',
          color: Color(0xFFC62828),
          backgroundColor: Color(0xFFFFEBEE),
          icon: Icons.cancel_outlined,
        );
      default:
        return const _EstablishmentValidationPresentation(
          label: 'En attente de validation',
          messageTitle: 'État de la demande',
          color: Color(0xFF7A5A00),
          backgroundColor: Color(0xFFFFF8E1),
          icon: Icons.schedule_outlined,
        );
    }
  }
}
