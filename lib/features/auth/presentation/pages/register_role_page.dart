import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:opassage/core/router/app_router.dart';
import 'package:opassage/core/theme/app_theme.dart';
import 'package:opassage/shared/models/user_role.dart';

class RegisterRolePage extends StatelessWidget {
  const RegisterRolePage({super.key});

  void _selectRole(BuildContext context, UserRole role) {
    context.push(AppRoutes.register, extra: role);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9F7FF),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _BackButton(onTap: () => context.pop()),
              const SizedBox(height: 46),
              Image.asset(
                'assets/images/logo_jaune.png',
                width: 270,
                fit: BoxFit.contain,
              ),
              const SizedBox(height: 70),
              const Text(
                'Quel est ton statut ?',
                style: TextStyle(
                  color: AppColors.primary,
                  fontSize: 34,
                  fontWeight: FontWeight.w900,
                  height: 1.05,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                "Je choisis mon objectif sur l'application",
                style: TextStyle(
                  color: AppColors.primary,
                  fontSize: 18,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 92),
              _RoleChoiceCard(
                icon: Icons.home_outlined,
                roleLabel: 'Hôte',
                title: 'Je possède un hébergement / espace',
                subtitle:
                    "Je l'enregistre et commence à accueillir\ndes O’Passeurs",
                onTap: () => _selectRole(context, UserRole.hote),
              ),
              const SizedBox(height: 28),
              _RoleChoiceCard(
                icon: Icons.person_outline,
                roleLabel: "O’Passeur",
                title: 'Je recherche un hébergement / espace',
                subtitle:
                    'Je veux profiter d’une belle expérience\ndans un établissement qui me sied',
                onTap: () => _selectRole(context, UserRole.opasseur),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BackButton extends StatelessWidget {
  final VoidCallback onTap;

  const _BackButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        width: 56,
        height: 56,
        decoration: BoxDecoration(
          border: Border.all(color: AppColors.accent, width: 2),
          borderRadius: BorderRadius.circular(14),
        ),
        child: const Icon(
          Icons.chevron_left_rounded,
          color: AppColors.accent,
          size: 34,
        ),
      ),
    );
  }
}

class _RoleChoiceCard extends StatelessWidget {
  final IconData icon;
  final String roleLabel;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _RoleChoiceCard({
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
          height: 124,
          decoration: BoxDecoration(
            border: Border.all(color: AppColors.primary, width: 2),
            borderRadius: BorderRadius.circular(22),
          ),
          child: Row(
            children: [
              Container(
                width: 154,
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
                      size: 36,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      roleLabel,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: AppColors.accent,
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontSize: 19,
                          fontWeight: FontWeight.w900,
                          height: 1.15,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        subtitle,
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontSize: 16,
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
