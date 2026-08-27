import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:opassage/core/api/dio_provider.dart';
import 'package:opassage/core/router/app_router.dart';
import 'package:opassage/core/security/biometric_provider.dart';
import 'package:opassage/core/theme/app_theme.dart';
import 'package:opassage/features/auth/presentation/providers/auth_notifier.dart';

/// Verrou local présenté à chaque nouvelle ouverture d'une session existante.
/// Le mot de passe est contrôlé par le backend et n'est jamais conservé sur
/// l'appareil. Le verrouillage système (empreinte, visage, schéma ou code)
/// constitue l'alternative lorsque l'utilisateur l'a activé.
class BiometricUnlockPage extends ConsumerStatefulWidget {
  const BiometricUnlockPage({super.key});

  @override
  ConsumerState<BiometricUnlockPage> createState() =>
      _BiometricUnlockPageState();
}

class _BiometricUnlockPageState extends ConsumerState<BiometricUnlockPage> {
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _authenticating = false;
  bool _checkingPassword = false;
  bool _deviceUnlockEnabled = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _prepareDeviceUnlock());
  }

  @override
  void dispose() {
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _prepareDeviceUnlock() async {
    final service = ref.read(biometricServiceProvider);
    final enabled = await service.isEnabled();
    if (!mounted) return;
    setState(() => _deviceUnlockEnabled = enabled);
    if (enabled) await _authenticateDevice();
  }

  Future<void> _authenticateDevice() async {
    if (_authenticating) return;
    setState(() {
      _authenticating = true;
      _error = null;
    });
    final success = await ref.read(biometricServiceProvider).authenticate();
    if (!mounted) return;
    setState(() => _authenticating = false);
    if (success) {
      _openHome();
    } else {
      setState(
          () => _error = 'Déverrouillage annulé. Utilise ton mot de passe.');
    }
  }

  Future<void> _unlockWithPassword() async {
    final password = _passwordController.text;
    if (_checkingPassword) return;
    if (password.length < 8) {
      setState(
          () => _error = 'Saisis ton mot de passe (au moins 8 caractères).');
      return;
    }
    setState(() {
      _checkingPassword = true;
      _error = null;
    });
    try {
      await ref.read(authRepositoryProvider).unlockApplication(password);
      if (mounted) _openHome();
    } catch (error) {
      if (mounted) {
        setState(
            () => _error = error.toString().replaceFirst('Exception: ', ''));
      }
    } finally {
      if (mounted) setState(() => _checkingPassword = false);
    }
  }

  void _openHome() {
    final user = ref.read(sessionManagerProvider).currentUser;
    context.go(homeRouteFor(user));
  }

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).height < 650 ||
        MediaQuery.sizeOf(context).width < 360;
    return Scaffold(
      backgroundColor: AppColors.primary,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 22 : 32,
            vertical: compact ? 20 : 34,
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: MediaQuery.sizeOf(context).height -
                  MediaQuery.paddingOf(context).vertical -
                  (compact ? 40 : 68),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Image.asset(
                  'assets/images/logo_jaune.png',
                  width: compact ? 165 : 210,
                  fit: BoxFit.contain,
                ),
                SizedBox(height: compact ? 24 : 38),
                Text(
                  'Ravi de te revoir',
                  style: TextStyle(
                    color: AppColors.accent,
                    fontSize: compact ? 25 : 30,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Saisis ton mot de passe pour ouvrir O’Passage.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    height: 1.35,
                  ),
                ),
                SizedBox(height: compact ? 22 : 30),
                TextField(
                  controller: _passwordController,
                  obscureText: _obscurePassword,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _unlockWithPassword(),
                  onChanged: (_) {
                    if (_error != null) setState(() => _error = null);
                  },
                  decoration: InputDecoration(
                    hintText: 'Mot de passe • au moins 8 caractères',
                    filled: true,
                    fillColor: Colors.white,
                    suffixIcon: IconButton(
                      onPressed: () => setState(
                        () => _obscurePassword = !_obscurePassword,
                      ),
                      icon: Icon(
                        _obscurePassword
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                      ),
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    _error!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.orangeAccent,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  height: compact ? 50 : 56,
                  child: ElevatedButton(
                    onPressed: _checkingPassword ? null : _unlockWithPassword,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.accent,
                      foregroundColor: AppColors.primary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: _checkingPassword
                        ? const SizedBox.square(
                            dimension: 21,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.primary,
                            ),
                          )
                        : const Text(
                            'Ouvrir l’application',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                  ),
                ),
                if (_deviceUnlockEnabled) ...[
                  const SizedBox(height: 14),
                  TextButton.icon(
                    onPressed: _authenticating ? null : _authenticateDevice,
                    icon: _authenticating
                        ? const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.accent,
                            ),
                          )
                        : const Icon(Icons.fingerprint_rounded),
                    label: const Text(
                      'Utiliser le verrouillage du téléphone',
                      textAlign: TextAlign.center,
                    ),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.accent,
                    ),
                  ),
                ],
                const SizedBox(height: 10),
                TextButton(
                  onPressed: () async {
                    await ref.read(authNotifierProvider.notifier).logout();
                    if (context.mounted) context.go(AppRoutes.login);
                  },
                  child: const Text(
                    'Utiliser un autre compte',
                    style: TextStyle(color: Colors.white70),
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
