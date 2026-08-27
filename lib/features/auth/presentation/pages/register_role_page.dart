import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:opassage/core/router/app_router.dart';
import 'package:opassage/core/theme/app_theme.dart';
import 'package:opassage/features/auth/presentation/widgets/auth_hero_carousel.dart';
import 'package:opassage/features/auth/domain/models/registration_draft.dart';
import 'package:opassage/shared/models/user_role.dart';

class RegisterRolePage extends StatelessWidget {
  final RegistrationDraft draft;

  const RegisterRolePage({super.key, required this.draft});

  void _selectRole(BuildContext context, UserRole role) {
    context.push(
      AppRoutes.register,
      extra: RegistrationDetails(draft: draft, role: role),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9F7FF),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final compact =
                constraints.maxHeight < 720 || constraints.maxWidth < 360;
            return SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                compact ? 16 : 24,
                compact ? 14 : 24,
                compact ? 16 : 24,
                compact ? 18 : 24,
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight - (compact ? 32 : 48),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _BackButton(
                      compact: compact,
                      onTap: () => context.pop(),
                    ),
                    SizedBox(height: compact ? 12 : 20),
                    AuthBrandLogo(
                      compact: compact,
                      assetPath: 'assets/images/logo_jaune.png',
                    ),
                    SizedBox(height: compact ? 20 : 32),
                    Text(
                      'Quel est ton statut ?',
                      style: TextStyle(
                        color: AppColors.primary,
                        fontSize: compact ? 27 : 34,
                        fontWeight: FontWeight.w900,
                        height: 1.05,
                      ),
                    ),
                    SizedBox(height: compact ? 6 : 10),
                    Text(
                      "Je choisis mon objectif sur l'application",
                      style: TextStyle(
                        color: AppColors.primary,
                        fontSize: compact ? 15 : 18,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    SizedBox(height: compact ? 24 : 40),
                    _RoleChoiceCard(
                      compact: compact,
                      icon: Icons.home_outlined,
                      roleLabel: 'Hôte',
                      title: 'Je possède un hébergement / espace',
                      subtitle:
                          "Je l'enregistre et commence à accueillir des O’Passeurs",
                      onTap: () => _selectRole(context, UserRole.hote),
                    ),
                    SizedBox(height: compact ? 14 : 20),
                    _RoleChoiceCard(
                      compact: compact,
                      icon: Icons.person_outline,
                      roleLabel: "O’Passeur",
                      title: 'Je recherche un hébergement / espace',
                      subtitle:
                          'Je veux profiter d’une belle expérience dans un établissement qui me sied',
                      onTap: () => _selectRole(context, UserRole.opasseur),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _BackButton extends StatelessWidget {
  final VoidCallback onTap;
  final bool compact;

  const _BackButton({required this.onTap, required this.compact});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        width: compact ? 48 : 56,
        height: compact ? 48 : 56,
        decoration: BoxDecoration(
          border: Border.all(color: AppColors.accent, width: 2),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Icon(
          Icons.chevron_left_rounded,
          color: AppColors.accent,
          size: compact ? 30 : 34,
        ),
      ),
    );
  }
}

class _RoleChoiceCard extends StatelessWidget {
  final bool compact;
  final IconData icon;
  final String roleLabel;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _RoleChoiceCard({
    required this.compact,
    required this.icon,
    required this.roleLabel,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Container(
          height: compact ? 205 : 124,
          decoration: BoxDecoration(
            border: Border.all(color: AppColors.primary, width: 2),
            borderRadius: BorderRadius.circular(22),
          ),
          child: Row(
            children: [
              Container(
                width: compact ? 92 : 154,
                height: double.infinity,
                decoration: const BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.horizontal(
                    left: Radius.circular(20),
                    right: Radius.circular(20),
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      icon,
                      color: AppColors.accent.withValues(alpha: 0.76),
                      size: compact ? 30 : 36,
                    ),
                    SizedBox(height: compact ? 5 : 8),
                    Text(
                      roleLabel,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.accent,
                        fontSize: compact ? 16 : 18,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: compact ? 10 : 18,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          color: AppColors.primary,
                          fontSize: compact ? 14 : 19,
                          fontWeight: FontWeight.w900,
                          height: 1.15,
                        ),
                      ),
                      SizedBox(height: compact ? 5 : 8),
                      Text(
                        subtitle,
                        style: TextStyle(
                          color: AppColors.primary,
                          fontSize: compact ? 12 : 16,
                          fontWeight: FontWeight.w500,
                          height: 1.15,
                        ),
                      ),
                    ],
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
