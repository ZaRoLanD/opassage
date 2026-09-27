import 'package:flutter/material.dart';
import 'package:opassage/core/router/app_router.dart';
import 'package:opassage/core/theme/app_theme.dart';

class HotePageHeader extends StatelessWidget {
  final String title;
  final String fallbackRoute;
  final VoidCallback? onBack;
  final bool showBack;
  final bool dense;

  const HotePageHeader({
    super.key,
    required this.title,
    this.fallbackRoute = AppRoutes.hoteHome,
    this.onBack,
    this.showBack = true,
    this.dense = false,
  });

  @override
  Widget build(BuildContext context) {
    final compact = dense && MediaQuery.sizeOf(context).width < 380;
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
          padding: compact
              ? const EdgeInsets.fromLTRB(12, 12, 12, 14)
              : const EdgeInsets.fromLTRB(16, 32, 16, 30),
          child: Row(
            children: [
              if (showBack) ...[
                SizedBox(
                  width: compact ? 40 : 44,
                  height: compact ? 40 : 44,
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
                    child: const Icon(Icons.arrow_back_ios_new, size: 19),
                  ),
                ),
                SizedBox(width: compact ? 10 : 12),
              ],
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    color: AppColors.accent,
                    fontSize: compact ? 18 : 23,
                    height: 1.12,
                    fontWeight: FontWeight.w900,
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
