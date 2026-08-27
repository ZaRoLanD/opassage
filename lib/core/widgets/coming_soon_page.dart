import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:opassage/core/theme/app_theme.dart';

class ComingSoonPage extends StatelessWidget {
  final String title;

  const ComingSoonPage({
    super.key,
    required this.title,
  });

  void _goBack(BuildContext context) {
    if (context.canPop()) {
      context.pop();
      return;
    }
    context.go('/');
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.sizeOf(context).height;
    final illustrationSize = (screenHeight * 0.34).clamp(240.0, 340.0);

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 30, 24, 36),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight:
                  screenHeight - MediaQuery.paddingOf(context).vertical - 66,
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Material(
                      color: Colors.white,
                      shape: RoundedRectangleBorder(
                        side: const BorderSide(
                          color: AppColors.primary,
                          width: 1.5,
                        ),
                        borderRadius: BorderRadius.circular(17),
                      ),
                      child: InkWell(
                        onTap: () => _goBack(context),
                        borderRadius: BorderRadius.circular(17),
                        child: const SizedBox.square(
                          dimension: 54,
                          child: Icon(
                            Icons.chevron_left_rounded,
                            color: AppColors.primary,
                            size: 36,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 18),
                    Expanded(
                      child: Text(
                        title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontSize: 27,
                          fontWeight: FontWeight.w900,
                          height: 1.05,
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: screenHeight < 700 ? 48 : 82),
                const Text(
                  'Bientôt disponible',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.primary,
                    fontSize: 30,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 34),
                Image.asset(
                  'assets/images/coming_soon.png',
                  width: illustrationSize,
                  height: illustrationSize,
                  fit: BoxFit.contain,
                ),
                SizedBox(height: screenHeight < 700 ? 36 : 68),
                const Text(
                  'On y travaille, cette fonctionnalité\nsera bientôt disponible !',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.primary,
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                    height: 1.05,
                  ),
                ),
                const SizedBox(height: 18),
                TextButton(
                  onPressed: () => _goBack(context),
                  child: const Text(
                    "Retourne à la page d'accueil stp.",
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppColors.primary,
                      fontSize: 17,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
