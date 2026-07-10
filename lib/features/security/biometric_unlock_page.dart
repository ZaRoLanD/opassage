import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:opassage/core/router/app_router.dart';
import 'package:opassage/features/auth/presentation/providers/auth_notifier.dart';
import 'package:opassage/core/security/biometric_provider.dart';
import 'package:opassage/core/theme/app_theme.dart';
import 'package:opassage/core/api/dio_provider.dart';

/// Page affichée au lancement quand :
/// - Session JWT valide
/// - biometric_enabled = true
///
/// L'utilisateur doit s'authentifier pour accéder à Home.
/// En cas d'échec, il peut se reconnecter avec son mot de passe.
class BiometricUnlockPage extends ConsumerStatefulWidget {
  const BiometricUnlockPage({super.key});

  @override
  ConsumerState<BiometricUnlockPage> createState() =>
      _BiometricUnlockPageState();
}

class _BiometricUnlockPageState extends ConsumerState<BiometricUnlockPage> {
  bool _isAuthenticating = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    // Lance automatiquement le prompt au chargement de la page
    WidgetsBinding.instance.addPostFrameCallback((_) => _authenticate());
  }

  Future<void> _authenticate() async {
    if (_isAuthenticating) return;
    setState(() {
      _isAuthenticating = true;
      _errorMessage = null;
    });

    final service = ref.read(biometricServiceProvider);
    final success = await service.authenticate();

    if (!mounted) return;

    if (success) {
      setState(() => _isAuthenticating = false);
      if (!mounted) return;
      final user = ref.read(sessionManagerProvider).currentUser;
      context.go(homeRouteFor(user));
    } else {
      setState(() {
        _isAuthenticating = false;
        _errorMessage = "Authentification échouée. Réessayez.";
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.primary,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Logo
                Image.asset(
                  'assets/images/logo_jaune.png',
                  width: 200,
                  fit: BoxFit.contain,
                ),
                const SizedBox(height: 48),

                // Icône biométrie
                GestureDetector(
                  onTap: _authenticate,
                  child: Container(
                    width: 88,
                    height: 88,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppColors.accent.withValues(alpha: 0.5),
                        width: 2,
                      ),
                    ),
                    child: _isAuthenticating
                        ? const Padding(
                            padding: EdgeInsets.all(24),
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: AppColors.accent,
                            ),
                          )
                        : const Icon(
                            Icons.fingerprint,
                            color: AppColors.accent,
                            size: 48,
                          ),
                  ),
                ),
                const SizedBox(height: 24),

                // Message
                Text(
                  _isAuthenticating
                      ? 'Authentification en cours...'
                      : 'Appuyez pour déverrouiller',
                  style: const TextStyle(
                    color: AppColors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w400,
                  ),
                ),

                // Erreur
                if (_errorMessage != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    _errorMessage!,
                    style: const TextStyle(
                      color: Colors.orangeAccent,
                      fontSize: 13,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],

                const SizedBox(height: 48),

                // Lien connexion mot de passe
                TextButton(
                  onPressed: () async {
                    // Vrai logout (via le repository) et non un simple
                    // closeSession() : le refresh token est révoqué côté
                    // serveur, sinon il resterait valide 7 jours.
                    await ref
                        .read(authNotifierProvider.notifier)
                        .logout();
                    if (context.mounted) context.go(AppRoutes.login);
                  },
                  child: const Text(
                    'Utiliser mon mot de passe',
                    style: TextStyle(
                      color: AppColors.accent,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      decoration: TextDecoration.underline,
                      decorationColor: AppColors.accent,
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
