import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:opassage/core/router/app_router.dart';
import 'package:opassage/core/theme/app_theme.dart';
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
                compact ? 14 : 24,
                compact ? 10 : 20,
                compact ? 14 : 24,
                compact ? 12 : 20,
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
                    SizedBox(height: compact ? 4 : 10),
                    SizedBox(
                      width: compact ? 180 : 220,
                      height: compact ? 52 : 64,
                      child: Image.asset(
                        'assets/images/logo_jaune.png',
                        fit: BoxFit.cover,
                        alignment: Alignment.center,
                      ),
                    ),
                    SizedBox(height: compact ? 10 : 18),
                    Text(
                      'Quel est ton statut ?',
                      style: TextStyle(
                        color: AppColors.primary,
                        fontSize: compact ? 23 : 30,
                        fontWeight: FontWeight.w900,
                        height: 1.05,
                      ),
                    ),
                    SizedBox(height: compact ? 4 : 7),
                    Text(
                      'Choisis comment utiliser O’Passage.',
                      style: TextStyle(
                        color: AppColors.primary,
                        fontSize: compact ? 13 : 16,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    SizedBox(height: compact ? 14 : 24),
                    _RoleChoiceCard(
                      compact: compact,
                      icon: Icons.home_outlined,
                      roleLabel: 'Hôte',
                      title: 'Je propose un hébergement',
                      subtitle: 'J’enregistre mon espace et accueille des '
                          'O’Passeurs.',
                      onTap: () => _selectRole(context, UserRole.hote),
                    ),
                    SizedBox(height: compact ? 10 : 14),
                    _RoleChoiceCard(
                      compact: compact,
                      icon: Icons.person_outline,
                      roleLabel: "O’Passeur",
                      title: 'Je recherche un hébergement',
                      subtitle: 'Je réserve un séjour adapté à mes envies.',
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
        width: compact ? 42 : 50,
        height: compact ? 42 : 50,
        decoration: BoxDecoration(
          border: Border.all(color: AppColors.accent, width: 2),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Icon(
          Icons.chevron_left_rounded,
          color: AppColors.accent,
          size: compact ? 27 : 31,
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
          height: compact ? 108 : 118,
          decoration: BoxDecoration(
            border: Border.all(color: AppColors.primary, width: 2),
            borderRadius: BorderRadius.circular(22),
          ),
          child: Row(
            children: [
              Container(
                width: compact ? 82 : 120,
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
                      size: compact ? 27 : 32,
                    ),
                    SizedBox(height: compact ? 3 : 6),
                    Text(
                      roleLabel,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: AppColors.accent,
                        fontSize: compact ? 14 : 16,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: compact ? 9 : 14,
                    vertical: compact ? 7 : 9,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: AppColors.primary,
                          fontSize: compact ? 13 : 16,
                          fontWeight: FontWeight.w900,
                          height: 1.1,
                        ),
                      ),
                      SizedBox(height: compact ? 4 : 6),
                      Text(
                        subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: AppColors.primary,
                          fontSize: compact ? 11 : 13,
                          fontWeight: FontWeight.w500,
                          height: 1.12,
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
