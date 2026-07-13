import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:opassage/core/router/app_router.dart';
import 'package:opassage/core/theme/app_theme.dart';
import 'package:opassage/core/utils/image_url.dart';
import 'package:opassage/features/hote/domain/models/host_models.dart';
import 'package:opassage/features/hote/presentation/providers/hote_providers.dart';
import 'package:opassage/features/hote/presentation/utils/hote_error_message.dart';
import 'package:opassage/features/hote/presentation/widgets/hote_page_header.dart';

class HoteEstablishmentsPage extends ConsumerWidget {
  const HoteEstablishmentsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final establishments = ref.watch(hoteEstablishmentsProvider);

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
              onRefresh: () => ref.refresh(hoteEstablishmentsProvider.future),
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
                data: (items) {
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
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
                    itemCount: items.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, index) => _EstablishmentCard(
                      establishment: items[index],
                    ),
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

class _EstablishmentCard extends StatelessWidget {
  final HostEstablishment establishment;

  const _EstablishmentCard({required this.establishment});

  @override
  Widget build(BuildContext context) {
    final photoUrl = ImageUrl.resolve(establishment.coverPhotoUrl);
    final location = [
      establishment.neighborhood,
      establishment.city,
    ].whereType<String>().where((value) => value.trim().isNotEmpty).join(', ');

    return Container(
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
            borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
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
                : Image.network(
                    photoUrl,
                    height: 132,
                    width: double.infinity,
                    fit: BoxFit.cover,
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
    );
  }
}
