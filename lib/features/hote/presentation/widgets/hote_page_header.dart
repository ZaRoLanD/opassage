import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:opassage/core/router/app_router.dart';
import 'package:opassage/core/theme/app_theme.dart';

class HotePageHeader extends StatelessWidget {
  final String title;
  final String fallbackRoute;
  final VoidCallback? onBack;
  final bool showBack;
  final bool showActions;

  const HotePageHeader({
    super.key,
    required this.title,
    this.fallbackRoute = AppRoutes.hoteHome,
    this.onBack,
    this.showBack = true,
    this.showActions = true,
  });

  @override
  Widget build(BuildContext context) {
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
          padding: const EdgeInsets.fromLTRB(18, 46, 18, 42),
          child: Row(
            children: [
              if (showBack) ...[
                SizedBox(
                  width: 52,
                  height: 52,
                  child: OutlinedButton(
                    onPressed: onBack ?? () => context.goBack(fallbackRoute),
                    style: OutlinedButton.styleFrom(
                      padding: EdgeInsets.zero,
                      foregroundColor: AppColors.accent,
                      side: const BorderSide(color: AppColors.accent, width: 2),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: const Icon(Icons.arrow_back_ios_new, size: 22),
                  ),
                ),
                const SizedBox(width: 18),
              ],
              Expanded(
                child: Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.accent,
                    fontSize: 28,
                    height: 1.05,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              if (showActions) ...[
                IconButton(
                  onPressed: () => context.push(AppRoutes.notifications),
                  icon: const Icon(
                    Icons.notifications_none,
                    color: AppColors.accent,
                    size: 34,
                  ),
                ),
                IconButton(
                  onPressed: () => context.go(AppRoutes.hoteProfileTab),
                  icon: const Icon(
                    Icons.menu,
                    color: AppColors.accent,
                    size: 38,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
