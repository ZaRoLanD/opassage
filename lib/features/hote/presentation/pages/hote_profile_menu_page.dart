import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:opassage/core/api/dio_provider.dart';
import 'package:opassage/core/router/app_router.dart';
import 'package:opassage/core/theme/app_theme.dart';
import 'package:opassage/core/utils/image_url.dart';
import 'package:opassage/core/utils/toast_service.dart';
import 'package:opassage/core/widgets/confirm_dialog.dart';
import 'package:opassage/core/widgets/menu_back_handler.dart';
import 'package:opassage/features/auth/presentation/providers/auth_notifier.dart';

class HoteProfileMenuPage extends ConsumerStatefulWidget {
  final bool wrapBackHandler;
  final ValueChanged<String?>? onOpenReservations;

  const HoteProfileMenuPage({
    super.key,
    this.wrapBackHandler = true,
    this.onOpenReservations,
  });

  @override
  ConsumerState<HoteProfileMenuPage> createState() =>
      _HoteProfileMenuPageState();
}

class _HoteProfileMenuPageState extends ConsumerState<HoteProfileMenuPage> {
  static const _background = Color(0xFFF0EFF5);
  bool _isUploadingProfilePhoto = false;

  Future<void> _uploadProfilePhoto() async {
    if (_isUploadingProfilePhoto) return;
    final image = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1200,
      imageQuality: 85,
    );
    if (image == null) return;

    setState(() => _isUploadingProfilePhoto = true);
    try {
      await ref.read(authRepositoryProvider).uploadProfilePhoto(image.path);
      if (mounted) setState(() => _isUploadingProfilePhoto = false);
    } catch (_) {
      if (!mounted) return;
      setState(() => _isUploadingProfilePhoto = false);
      ToastService.error(context, 'Impossible de mettre a jour la photo');
    }
  }

  void _soon(String feature) {
    ToastService.info(context, '$feature - bientot disponible');
  }

  void _openReservations(String filter) {
    final callback = widget.onOpenReservations;
    if (callback != null) {
      callback(filter);
      return;
    }
    context.go(AppRoutes.hoteReservationsFilteredPath(filter));
  }

  Future<void> _confirmLogout() async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Veux tu vraiment te\ndeconnecter ?',
    );
    if (!confirmed || !mounted) return;
    await ref.read(authNotifierProvider.notifier).logout();
    if (mounted) context.go(AppRoutes.login);
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = ref.watch(sessionManagerProvider).currentUser;
    final firstName = currentUser?.firstName ?? 'Hote';

    final page = Scaffold(
      backgroundColor: _background,
      body: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(
            child: _HoteMenuHeader(
              firstName: firstName,
              profilePhotoUrl: currentUser?.profilePhotoUrl,
              isUploading: _isUploadingProfilePhoto,
              onUploadProfilePhoto: _uploadProfilePhoto,
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 20)),
          const SliverToBoxAdapter(
            child: _InfoBanner(
              message:
                  "Heberge les OPasseurs dans ton etablissement et gagne des revenus en ameliorant ton taux d'occupation.",
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 28)),
          const SliverToBoxAdapter(child: _SectionTitle('MENU')),
          SliverToBoxAdapter(
            child: _MenuList(
              items: [
                _MenuEntry(
                  icon: Icons.assignment_turned_in_outlined,
                  label: 'Mes reservations confirmees',
                  onTap: () => _openReservations('CONFIRMED'),
                ),
                _MenuEntry(
                  icon: Icons.account_balance_wallet_outlined,
                  label: 'Mon wallet',
                  onTap: () => context.go(AppRoutes.hoteWalletTab),
                ),
                _MenuEntry(
                  icon: Icons.campaign_outlined,
                  label: 'Sponsoring',
                  onTap: () => context.push(AppRoutes.hoteSponsorship),
                ),
                _MenuEntry(
                  icon: Icons.confirmation_number_outlined,
                  label: 'Incentives & Gestion client',
                  onTap: () => _soon('Incentives & Gestion client'),
                ),
              ],
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 28)),
          const SliverToBoxAdapter(child: _SectionTitle('INFORMATIONS UTILES')),
          const SliverToBoxAdapter(child: SizedBox(height: 12)),
          const SliverToBoxAdapter(child: _InfoCardsCarousel()),
          const SliverToBoxAdapter(child: SizedBox(height: 28)),
          const SliverToBoxAdapter(child: _SectionTitle('ACCUEIL')),
          SliverToBoxAdapter(
            child: _MenuList(
              items: [
                _MenuEntry(
                  icon: Icons.notifications_none,
                  label: 'Mes nouvelles commandes',
                  onTap: () => _openReservations('PENDING'),
                ),
                _MenuEntry(
                  icon: Icons.access_time,
                  label: 'Aides et gestion du compte',
                  onTap: () => context.push(AppRoutes.hoteHelpAccount),
                ),
                _MenuEntry(
                  icon: Icons.event_available_outlined,
                  label: 'Mes reservations fournies',
                  onTap: () => _openReservations('FULFILLED'),
                ),
                _MenuEntry(
                  icon: Icons.logout,
                  label: 'Deconnexion',
                  color: const Color(0xFFE5484D),
                  onTap: _confirmLogout,
                ),
              ],
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 40)),
        ],
      ),
    );

    if (!widget.wrapBackHandler) return page;

    return MenuBackHandler(
      fallbackRoute: AppRoutes.hoteHome,
      child: page,
    );
  }
}

class _HoteMenuHeader extends StatelessWidget {
  final String firstName;
  final String? profilePhotoUrl;
  final bool isUploading;
  final VoidCallback onUploadProfilePhoto;

  const _HoteMenuHeader({
    required this.firstName,
    required this.profilePhotoUrl,
    required this.isUploading,
    required this.onUploadProfilePhoto,
  });

  @override
  Widget build(BuildContext context) {
    final resolvedUrl = ImageUrl.resolve(profilePhotoUrl);

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(34),
          bottomRight: Radius.circular(34),
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 34, 24, 42),
          child: Row(
            children: [
              GestureDetector(
                onTap: onUploadProfilePhoto,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    CircleAvatar(
                      radius: 36,
                      backgroundColor: AppColors.accent.withValues(alpha: 0.2),
                      backgroundImage: resolvedUrl != null
                          ? NetworkImage(resolvedUrl)
                          : null,
                      child: resolvedUrl == null
                          ? const Icon(
                              Icons.person,
                              color: AppColors.accent,
                              size: 40,
                            )
                          : null,
                    ),
                    Positioned(
                      top: -2,
                      right: -2,
                      child: Container(
                        width: 22,
                        height: 22,
                        decoration: const BoxDecoration(
                          color: AppColors.accent,
                          shape: BoxShape.circle,
                        ),
                        child: isUploading
                            ? const Padding(
                                padding: EdgeInsets.all(4),
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: AppColors.primary,
                                ),
                              )
                            : const Icon(
                                Icons.add,
                                color: AppColors.primary,
                                size: 15,
                              ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 22),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Bonjour $firstName',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.accent,
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Row(
                      children: [
                        Icon(
                          Icons.star_border,
                          color: AppColors.accent,
                          size: 22,
                        ),
                        SizedBox(width: 4),
                        Text(
                          'Hote',
                          style: TextStyle(
                            color: AppColors.accent,
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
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
      ),
    );
  }
}

class _InfoBanner extends StatelessWidget {
  final String message;

  const _InfoBanner({required this.message});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: AppColors.primary,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            const Icon(Icons.privacy_tip_outlined,
                color: AppColors.accent, size: 34),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(
                  color: AppColors.accent,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  height: 1.15,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String label;

  const _SectionTitle(this.label);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Text(
        label,
        style: const TextStyle(
          color: AppColors.primary,
          fontSize: 20,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}

class _MenuEntry {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? color;

  const _MenuEntry({
    required this.icon,
    required this.label,
    required this.onTap,
    this.color,
  });
}

class _MenuList extends StatelessWidget {
  final List<_MenuEntry> items;

  const _MenuList({required this.items});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        children: [
          for (int i = 0; i < items.length; i++)
            _MenuTile(entry: items[i], isLast: i == items.length - 1),
        ],
      ),
    );
  }
}

class _MenuTile extends StatelessWidget {
  final _MenuEntry entry;
  final bool isLast;

  const _MenuTile({required this.entry, required this.isLast});

  @override
  Widget build(BuildContext context) {
    final color = entry.color ?? AppColors.primary;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: entry.onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 18),
          decoration: BoxDecoration(
            border: isLast
                ? null
                : const Border(
                    bottom: BorderSide(color: Color(0xFFE4E0EA)),
                  ),
          ),
          child: Row(
            children: [
              SizedBox(
                width: 44,
                child: Icon(entry.icon, color: color, size: 28),
              ),
              const SizedBox(width: 18),
              Expanded(
                child: Text(
                  entry.label,
                  style: TextStyle(
                    color: color,
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoCardsCarousel extends StatelessWidget {
  const _InfoCardsCarousel();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 160,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 24),
        itemCount: 2,
        separatorBuilder: (_, __) => const SizedBox(width: 18),
        itemBuilder: (_, __) => Container(
          width: 320,
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(8),
          ),
        ),
      ),
    );
  }
}
