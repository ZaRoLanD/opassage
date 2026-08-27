import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:opassage/core/router/app_router.dart';
import 'package:opassage/core/theme/app_theme.dart';
import 'package:opassage/core/utils/image_url.dart';
import 'package:opassage/features/notifications/presentation/providers/notification_providers.dart';

class HomeHeader extends ConsumerWidget {
  final String firstName;
  final String? profilePhotoUrl;
  final VoidCallback? onUploadProfilePhoto;

  const HomeHeader({
    super.key,
    required this.firstName,
    this.profilePhotoUrl,
    this.onUploadProfilePhoto,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unreadCount = ref.watch(unreadNotificationCountProvider).value ?? 0;

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.only(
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
                        _ProfileAvatar(profilePhotoUrl: profilePhotoUrl),
                        Positioned(
                          bottom: 0,
                          right: 0,
                          child: Container(
                            width: 18,
                            height: 18,
                            decoration: const BoxDecoration(
                              color: AppColors.accent,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.add,
                              color: AppColors.primary,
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
                          style: const TextStyle(
                            color: AppColors.accent,
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Row(
                          children: const [
                            Icon(Icons.star_border,
                                color: AppColors.accent, size: 14),
                            SizedBox(width: 4),
                            Text(
                              "O'Passeur classic",
                              style: TextStyle(
                                color: AppColors.accent,
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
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
                        onTap: () => context.push(AppRoutes.contactUs),
                      ),
                      const SizedBox(width: 8),
                      _HeaderIcon(
                        icon: Icons.notifications_outlined,
                        badgeCount: unreadCount,
                        onTap: () async {
                          await context.push(AppRoutes.notifications);
                          ref.invalidate(unreadNotificationCountProvider);
                        },
                      ),
                      const SizedBox(width: 8),
                      _HeaderIcon(
                        icon: Icons.menu,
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
                  color: AppColors.accent,
                  borderRadius: BorderRadius.circular(20),
                  child: InkWell(
                    onTap: () => context.push(
                      AppRoutes.comingSoon,
                      extra: "J'accède à un traitement de VIP",
                    ),
                    borderRadius: BorderRadius.circular(20),
                    child: const Padding(
                      padding:
                          EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      child: Text(
                        "j'accède à un\ntraitement de VIP",
                        style: TextStyle(
                          color: AppColors.primary,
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

  const _ProfileAvatar({this.profilePhotoUrl});

  @override
  Widget build(BuildContext context) {
    final resolvedUrl = ImageUrl.resolve(profilePhotoUrl);

    return CircleAvatar(
      radius: 28,
      backgroundColor: AppColors.accent.withValues(alpha: 0.2),
      backgroundImage: resolvedUrl != null ? NetworkImage(resolvedUrl) : null,
      child: resolvedUrl == null
          ? const Icon(Icons.person, color: AppColors.accent, size: 32)
          : null,
    );
  }
}

class _HeaderIcon extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  final int badgeCount;
  const _HeaderIcon({required this.icon, this.onTap, this.badgeCount = 0});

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
              color: Colors.white.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: AppColors.white, size: 20),
          ),
          if (badgeCount > 0)
            Positioned(
              right: -2,
              top: -2,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
                decoration: BoxDecoration(
                  color: AppColors.accent,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  badgeCount > 99 ? '99+' : '$badgeCount',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppColors.primary,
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
