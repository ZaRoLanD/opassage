import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:opassage/core/router/app_router.dart';
import 'package:opassage/core/theme/app_theme.dart';
import 'package:opassage/core/utils/image_url.dart';
import 'package:opassage/features/notifications/presentation/providers/notification_providers.dart';
import 'package:opassage/features/profile/premium_subscriptions_provider.dart';

class HomeHeader extends ConsumerWidget {
  final String userId;
  final String firstName;
  final String? profilePhotoUrl;
  final VoidCallback? onUploadProfilePhoto;

  const HomeHeader({
    super.key,
    required this.userId,
    required this.firstName,
    this.profilePhotoUrl,
    this.onUploadProfilePhoto,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unreadCount = ref.watch(unreadNotificationCountProvider).value ?? 0;
    final subscriptions =
        ref.watch(premiumSubscriptionsProvider(userId)).valueOrNull;
    final isPremium = subscriptions != null && hasActivePremium(subscriptions);
    final foreground = isPremium ? AppColors.primary : AppColors.accent;
    final tierLabel = subscriptions == null
        ? "O'Passeur"
        : isPremium
            ? "O'Passeur Premium"
            : "O'Passeur Classic";

    return Container(
      key: const Key('opasseur-home-header'),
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
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          child: Column(
            children: [
              Row(
                children: [
                  GestureDetector(
                    onTap: onUploadProfilePhoto,
                    child: Stack(
                      children: [
                        _ProfileAvatar(
                          profilePhotoUrl: profilePhotoUrl,
                          foreground: foreground,
                        ),
                        Positioned(
                          bottom: 0,
                          right: 0,
                          child: Container(
                            width: 18,
                            height: 18,
                            decoration: BoxDecoration(
                              color: foreground,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.add,
                              color: isPremium
                                  ? AppColors.accent
                                  : AppColors.primary,
                              size: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Bonjour $firstName',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: foreground,
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Row(
                          children: [
                            Icon(Icons.star_border,
                                color: foreground, size: 14),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                tierLabel,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: foreground,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Row(
                    children: [
                      _HeaderIcon(
                        icon: Icons.headset_mic_outlined,
                        isPremium: isPremium,
                        onTap: () => context.push(AppRoutes.contactUs),
                      ),
                      const SizedBox(width: 8),
                      _HeaderIcon(
                        icon: Icons.notifications_outlined,
                        isPremium: isPremium,
                        badgeCount: unreadCount,
                        onTap: () async {
                          await context.push(AppRoutes.notifications);
                          ref.invalidate(unreadNotificationCountProvider);
                        },
                      ),
                      const SizedBox(width: 8),
                      _HeaderIcon(
                        icon: Icons.menu,
                        isPremium: isPremium,
                        onTap: () => context.push(AppRoutes.profile),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerRight,
                child: Material(
                  color: isPremium ? AppColors.primary : AppColors.accent,
                  borderRadius: BorderRadius.circular(20),
                  child: InkWell(
                    onTap: () => context.push(AppRoutes.premium),
                    borderRadius: BorderRadius.circular(20),
                    child: Padding(
                      padding:
                          EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      child: Text(
                        isPremium
                            ? 'Mon abonnement\nPremium'
                            : "j'accède à un\ntraitement de VIP",
                        style: TextStyle(
                          color:
                              isPremium ? AppColors.accent : AppColors.primary,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          height: 1.3,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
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

class _ProfileAvatar extends StatelessWidget {
  final String? profilePhotoUrl;
  final Color foreground;

  const _ProfileAvatar({this.profilePhotoUrl, required this.foreground});

  @override
  Widget build(BuildContext context) {
    final resolvedUrl = ImageUrl.resolve(profilePhotoUrl);

    return CircleAvatar(
      radius: 28,
      backgroundColor: foreground.withValues(alpha: 0.2),
      backgroundImage: resolvedUrl != null ? NetworkImage(resolvedUrl) : null,
      child: resolvedUrl == null
          ? Icon(Icons.person, color: foreground, size: 32)
          : null,
    );
  }
}

class _HeaderIcon extends StatelessWidget {
  final IconData icon;
  final bool isPremium;
  final VoidCallback? onTap;
  final int badgeCount;
  const _HeaderIcon({
    required this.icon,
    required this.isPremium,
    this.onTap,
    this.badgeCount = 0,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: isPremium
                  ? AppColors.primary.withValues(alpha: 0.1)
                  : Colors.white.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              color: isPremium ? AppColors.primary : AppColors.white,
              size: 20,
            ),
          ),
          if (badgeCount > 0)
            Positioned(
              right: -2,
              top: -2,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
                decoration: BoxDecoration(
                  color: isPremium ? AppColors.primary : AppColors.accent,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  badgeCount > 99 ? '99+' : '$badgeCount',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: isPremium ? AppColors.accent : AppColors.primary,
                    fontSize: 9.5,
                    height: 1,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
