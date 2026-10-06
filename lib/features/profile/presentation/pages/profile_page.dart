import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:opassage/core/api/dio_provider.dart';
import 'package:opassage/core/router/app_router.dart';
import 'package:opassage/core/theme/app_theme.dart';
import 'package:opassage/core/utils/image_url.dart';
import 'package:opassage/core/widgets/confirm_dialog.dart';
import 'package:opassage/core/widgets/menu_back_handler.dart';
import 'package:opassage/features/auth/presentation/providers/auth_notifier.dart';
import 'package:opassage/features/home/presentation/widgets/home_bottom_nav_bar.dart';
import 'package:opassage/features/profile/premium_subscriptions_provider.dart';
import 'package:opassage/shared/models/user_role.dart';
import 'package:share_plus/share_plus.dart';

class ProfilePage extends ConsumerStatefulWidget {
  const ProfilePage({super.key});

  @override
  ConsumerState<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends ConsumerState<ProfilePage> {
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
      if (!mounted) return;
      setState(() => _isUploadingProfilePhoto = false);
    } catch (_) {
      if (!mounted) return;
      setState(() => _isUploadingProfilePhoto = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Impossible de mettre à jour la photo')),
      );
    }
  }

  void _notifyComingSoon() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Cette section sera branchée prochainement.'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _confirmLogout() async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Veux tu vraiment te\ndéconnecter ?',
    );
    if (!confirmed) return;
    if (!mounted) return;

    await ref.read(authNotifierProvider.notifier).logout();
    if (!mounted) return;
    context.go(AppRoutes.login);
  }

  void _handleBottomNavTap(int index) {
    if (index == 0) {
      context.go(AppRoutes.home);
      return;
    }
    if (index == 1) {
      context.go(AppRoutes.orders);
      return;
    }
    if (index == 2) {
      context.go(AppRoutes.history);
      return;
    }
    if (index == 3) {
      context.go(AppRoutes.favorites);
      return;
    }
    if (index == 4) return;

    _notifyComingSoon();
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = ref.watch(sessionManagerProvider).currentUser;
    final firstName = currentUser?.firstName ?? 'vous';
    final isHost = currentUser?.roles.contains(UserRole.hote) ?? false;
    final isPremium = !isHost && ref.watch(isOpasseurPremiumProvider);
    final roleLabel = isHost
        ? 'Hôte'
        : isPremium
            ? "O'Passeur Premium"
            : "O'Passeur";

    return MenuBackHandler(
      child: Scaffold(
        backgroundColor: _background,
        body: Stack(
          children: [
            CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverToBoxAdapter(
                  child: _ProfileHeader(
                    firstName: firstName,
                    roleLabel: roleLabel,
                    isPremium: isPremium,
                    profilePhotoUrl: currentUser?.profilePhotoUrl,
                    isUploading: _isUploadingProfilePhoto,
                    onUploadProfilePhoto: _uploadProfilePhoto,
                  ),
                ),
                const SliverToBoxAdapter(child: SizedBox(height: 20)),
                SliverToBoxAdapter(
                  child: _InfoBanner(
                    icon: Icons.local_offer_outlined,
                    message: "Profite de réductions exclusives grâce à tes "
                        "codes promo et retrouve tes établissements préférés "
                        "en un instant.",
                  ),
                ),
                const SliverToBoxAdapter(child: SizedBox(height: 28)),
                SliverToBoxAdapter(
                  child: _SectionTitle('MENU'),
                ),
                SliverToBoxAdapter(
                  child: _MenuList(
                    items: [
                      _MenuEntry(
                        icon: Icons.assignment_outlined,
                        label: 'Mes réservations confirmées',
                        onTap: () => context
                            .push(AppRoutes.ordersFilteredPath('CONFIRMED')),
                      ),
                      _MenuEntry(
                        icon: Icons.favorite_border,
                        label: 'Favoris',
                        onTap: () => context.push(AppRoutes.favorites),
                      ),
                      _MenuEntry(
                        icon: Icons.confirmation_number_outlined,
                        label: 'Codes promo & Privilèges',
                        onTap: () => context.push(AppRoutes.promoCodes),
                      ),
                      _MenuEntry(
                        icon: Icons.workspace_premium_outlined,
                        label: 'O’Passeur Premium',
                        onTap: () => context.push(AppRoutes.premium),
                      ),
                    ],
                  ),
                ),
                const SliverToBoxAdapter(child: SizedBox(height: 28)),
                SliverToBoxAdapter(
                  child: _SectionTitle('INFORMATIONS UTILES'),
                ),
                const SliverToBoxAdapter(child: SizedBox(height: 12)),
                const SliverToBoxAdapter(child: _InfoCardsCarousel()),
                const SliverToBoxAdapter(child: SizedBox(height: 28)),
                SliverToBoxAdapter(
                  child: _SectionTitle('ACCUEIL'),
                ),
                SliverToBoxAdapter(
                  child: _MenuList(
                    items: [
                      _MenuEntry(
                        icon: Icons.notifications_none,
                        label: 'Mes nouvelles commandes',
                        onTap: () => context.go(AppRoutes.orders),
                      ),
                      _MenuEntry(
                        icon: Icons.access_time,
                        label: 'Aides et gestion du compte',
                        onTap: () => context.push(AppRoutes.accountSettings),
                      ),
                      _MenuEntry(
                        icon: Icons.event_available_outlined,
                        label: 'Mes réservations usées',
                        onTap: () => context
                            .push(AppRoutes.ordersFilteredPath('EXPIRED')),
                      ),
                      _MenuEntry(
                        icon: Icons.logout,
                        label: 'Déconnexion',
                        color: const Color(0xFFE5484D),
                        onTap: _confirmLogout,
                      ),
                    ],
                  ),
                ),
                const SliverToBoxAdapter(child: SizedBox(height: 140)),
              ],
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: HomeBottomNavBar(
                currentIndex: 4,
                onTap: _handleBottomNavTap,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Header ─────────────────────────────────────────

class _ProfileHeader extends StatelessWidget {
  final String firstName;
  final String roleLabel;
  final bool isPremium;
  final String? profilePhotoUrl;
  final bool isUploading;
  final VoidCallback onUploadProfilePhoto;

  const _ProfileHeader({
    required this.firstName,
    required this.roleLabel,
    required this.isPremium,
    required this.profilePhotoUrl,
    required this.isUploading,
    required this.onUploadProfilePhoto,
  });

  @override
  Widget build(BuildContext context) {
    final resolvedUrl = ImageUrl.resolve(profilePhotoUrl);
    final foreground = isPremium ? AppColors.primary : AppColors.accent;

    return Container(
      decoration: BoxDecoration(
        color: isPremium ? AppColors.accent : AppColors.primary,
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(28),
          bottomRight: Radius.circular(28),
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
          child: Row(
            children: [
              GestureDetector(
                onTap: onUploadProfilePhoto,
                child: Stack(
                  children: [
                    CircleAvatar(
                      radius: 34,
                      backgroundColor: foreground.withValues(alpha: 0.2),
                      backgroundImage: resolvedUrl != null
                          ? NetworkImage(resolvedUrl)
                          : null,
                      child: resolvedUrl == null
                          ? Icon(Icons.person, color: foreground, size: 38)
                          : null,
                    ),
                    Positioned(
                      bottom: 0,
                      right: 0,
                      child: Container(
                        width: 22,
                        height: 22,
                        decoration: BoxDecoration(
                          color: foreground,
                          shape: BoxShape.circle,
                        ),
                        child: isUploading
                            ? Padding(
                                padding: EdgeInsets.all(4),
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: isPremium
                                      ? AppColors.accent
                                      : AppColors.primary,
                                ),
                              )
                            : Icon(Icons.add,
                                color: isPremium
                                    ? AppColors.accent
                                    : AppColors.primary,
                                size: 14),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Bonjour $firstName',
                      softWrap: true,
                      style: TextStyle(
                        color: foreground,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Icon(Icons.star_border, color: foreground, size: 16),
                        const SizedBox(width: 4),
                        Text(
                          roleLabel,
                          style: TextStyle(
                            color: foreground,
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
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

// ── Bandeau info ───────────────────────────────────

class _InfoBanner extends StatelessWidget {
  final IconData icon;
  final String message;

  const _InfoBanner({required this.icon, required this.message});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: AppColors.primary,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: AppColors.accent, size: 26),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(
                  color: AppColors.accent,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  height: 1.35,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Titre de section ───────────────────────────────

class _SectionTitle extends StatelessWidget {
  final String label;

  const _SectionTitle(this.label);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Text(
        label,
        style: const TextStyle(
          color: AppColors.primary,
          fontSize: 15,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.4,
        ),
      ),
    );
  }
}

// ── Liste de menu ──────────────────────────────────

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
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          children: [
            for (int i = 0; i < items.length; i++)
              _MenuTile(entry: items[i], isLast: i == items.length - 1),
          ],
        ),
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
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
          decoration: BoxDecoration(
            border: isLast
                ? null
                : const Border(
                    bottom: BorderSide(color: Color(0xFFEDEAF3)),
                  ),
          ),
          child: Row(
            children: [
              Icon(entry.icon, color: color, size: 22),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  entry.label,
                  style: TextStyle(
                    color: color,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Icon(Icons.chevron_right, color: color.withValues(alpha: 0.6)),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Carrousel d'informations ───────────────────────

class _InfoCardsCarousel extends StatelessWidget {
  const _InfoCardsCarousel();

  static const _cards = [
    (
      icon: Icons.card_giftcard,
      title: 'Parraine tes amis',
      subtitle: 'Partage ton code et gagne 1 000 FCFA.',
    ),
    (
      icon: Icons.support_agent,
      title: 'Besoin d\'aide ?',
      subtitle: 'Notre support est disponible 7j/7 pour toi.',
    ),
  ];

  void _openCard(BuildContext context, int index) {
    if (index == 0) {
      _showReferralSheet(context);
      return;
    }
    context.push(AppRoutes.contactUs);
  }

  void _showReferralSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => const _ReferralSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 150,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: _cards.length,
        separatorBuilder: (_, __) => const SizedBox(width: 14),
        itemBuilder: (context, index) {
          final card = _cards[index];
          return SizedBox(
            width: 260,
            child: Material(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(20),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => _openCard(context, index),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Icon(card.icon, color: AppColors.accent, size: 26),
                          const Icon(
                            Icons.arrow_forward,
                            color: AppColors.accent,
                            size: 20,
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        card.title,
                        style: const TextStyle(
                          color: AppColors.accent,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        card.subtitle,
                        style: TextStyle(
                          color: AppColors.white.withValues(alpha: 0.85),
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          height: 1.3,
                        ),
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _ReferralSheet extends ConsumerStatefulWidget {
  const _ReferralSheet();

  @override
  ConsumerState<_ReferralSheet> createState() => _ReferralSheetState();
}

class _ReferralSheetState extends ConsumerState<_ReferralSheet> {
  late Future<Map<String, dynamic>> _overviewFuture;

  @override
  void initState() {
    super.initState();
    _overviewFuture = _loadOverview();
  }

  Future<Map<String, dynamic>> _loadOverview() async {
    final response = await ref.read(dioProvider).get('/referrals/me');
    final body = response.data as Map<String, dynamic>;
    final data = body['data'];
    if (body['success'] != true || data is! Map<String, dynamic>) {
      throw Exception(body['message']?.toString() ?? 'Parrainage indisponible');
    }
    return data;
  }

  Future<void> _copy(BuildContext context, String value, String label) async {
    await Clipboard.setData(ClipboardData(text: value));
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$label copié')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>>(
      future: _overviewFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const _ReferralSheetBody(
              child: Center(
                  child: CircularProgressIndicator(color: AppColors.primary)));
        }
        if (snapshot.hasError || snapshot.data == null) {
          return _ReferralSheetBody(
            child: Center(
                child: TextButton.icon(
              onPressed: () =>
                  setState(() => _overviewFuture = _loadOverview()),
              icon: const Icon(Icons.refresh),
              label: const Text('Impossible de charger. Réessayer'),
            )),
          );
        }
        final overview = snapshot.data!;
        final code = overview['referralCode']?.toString() ?? '';
        final inviteUrl = overview['inviteUrl']?.toString() ?? '';
        return _ReferralSheetBody(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.card_giftcard,
                  color: AppColors.primary, size: 48),
              const SizedBox(height: 12),
              const Text('Parraine tes amis',
                  style: TextStyle(
                      color: AppColors.primary,
                      fontSize: 23,
                      fontWeight: FontWeight.w900)),
              const SizedBox(height: 10),
              const Text(
                  "Vous gagnez 1 000 FCFA lorsque toi et ton ami(e) avez chacun terminé une réservation d'au moins 15 000 FCFA.",
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.textPrimary, height: 1.35)),
              const SizedBox(height: 20),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(12)),
                child: Column(children: [
                  const Text('TON CODE',
                      style: TextStyle(
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  Text(code,
                      style: const TextStyle(
                          color: AppColors.primary,
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.5)),
                  TextButton.icon(
                      onPressed: () => _copy(context, code, 'Code'),
                      icon: const Icon(Icons.copy_outlined, size: 18),
                      label: const Text('Copier le code')),
                ]),
              ),
              const SizedBox(height: 14),
              Row(children: [
                _ReferralStat(
                    label: 'Invités',
                    value: '${overview['invitedCount'] ?? 0}'),
                const SizedBox(width: 8),
                _ReferralStat(
                    label: 'En attente',
                    value: '${overview['pendingCount'] ?? 0}'),
                const SizedBox(width: 8),
                _ReferralStat(
                    label: 'Bonus', value: '${overview['rewardedCount'] ?? 0}'),
              ]),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton.icon(
                  onPressed: () => Share.share(
                      "Rejoins-moi sur O'Passage avec mon lien : $inviteUrl"),
                  icon: const Icon(Icons.share_outlined),
                  label: const Text("J'invite mon ami(e)"),
                  style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: AppColors.accent,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12))),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ReferralSheetBody extends StatelessWidget {
  final Widget child;
  const _ReferralSheetBody({required this.child});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 28),
        decoration: const BoxDecoration(
          color: Color(0xFFFCF5DE),
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: SingleChildScrollView(child: child),
      ),
    );
  }
}

class _ReferralStat extends StatelessWidget {
  final String label;
  final String value;
  const _ReferralStat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) => Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
              color: AppColors.white.withValues(alpha: 0.75),
              borderRadius: BorderRadius.circular(10)),
          child: Column(children: [
            Text(value,
                style: const TextStyle(
                    color: AppColors.primary,
                    fontSize: 18,
                    fontWeight: FontWeight.w900)),
            Text(label,
                style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 11,
                    fontWeight: FontWeight.w700)),
          ]),
        ),
      );
}
