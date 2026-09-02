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
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final compact =
                constraints.maxHeight < 700 || constraints.maxWidth < 360;
            final veryCompact = constraints.maxHeight < 590;
            final horizontalPadding = compact ? 14.0 : 24.0;
            final backSize = veryCompact ? 40.0 : (compact ? 46.0 : 54.0);

            return Padding(
              padding: EdgeInsets.fromLTRB(
                horizontalPadding,
                veryCompact ? 8 : (compact ? 12 : 24),
                horizontalPadding,
                veryCompact ? 8 : (compact ? 12 : 22),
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
                          child: SizedBox.square(
                            dimension: backSize,
                            child: Icon(
                              Icons.chevron_left_rounded,
                              color: AppColors.primary,
                              size: compact ? 29 : 36,
                            ),
                          ),
                        ),
                      ),
                      SizedBox(width: compact ? 10 : 18),
                      Expanded(
                        child: Text(
                          title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: AppColors.primary,
                            fontSize: veryCompact ? 18 : (compact ? 21 : 27),
                            fontWeight: FontWeight.w900,
                            height: 1.05,
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: veryCompact ? 8 : (compact ? 16 : 30)),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      'Bientôt disponible',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.primary,
                        fontSize: veryCompact ? 21 : (compact ? 25 : 30),
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  SizedBox(height: veryCompact ? 6 : (compact ? 12 : 22)),
                  Expanded(
                    child: Center(
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: compact ? 250 : 340,
                          maxHeight: compact ? 250 : 340,
                        ),
                        child: Image.asset(
                          'assets/images/coming_soon.png',
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),
                  ),
                  SizedBox(height: veryCompact ? 5 : (compact ? 10 : 20)),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      'On y travaille, cette fonctionnalité\n'
                      'sera bientôt disponible !',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.primary,
                        fontSize: veryCompact ? 16 : (compact ? 19 : 24),
                        fontWeight: FontWeight.w900,
                        height: 1.05,
                      ),
                    ),
                  ),
                  SizedBox(height: veryCompact ? 2 : (compact ? 5 : 10)),
                  TextButton(
                    onPressed: () => _goBack(context),
                    style: TextButton.styleFrom(
                      minimumSize: Size.zero,
                      padding: EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: veryCompact ? 3 : 7,
                      ),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: Text(
                      "Retourne à la page d'accueil stp.",
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.primary,
                        fontSize: veryCompact ? 12 : (compact ? 14 : 17),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
