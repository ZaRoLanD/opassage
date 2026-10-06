import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:opassage/core/api/dio_provider.dart';
import 'package:opassage/core/router/app_router.dart';
import 'package:opassage/core/security/biometric_provider.dart';
import 'package:opassage/core/theme/app_theme.dart';
import 'package:opassage/core/utils/image_url.dart';
import 'package:opassage/features/auth/presentation/providers/auth_notifier.dart';
import 'package:opassage/features/profile/premium_subscriptions_provider.dart';

/// Verrou local présenté à chaque nouvelle ouverture d'une session existante.
/// Le verrouillage du téléphone est proposé en priorité lorsqu'il a été activé
/// (empreinte, visage, PIN, schéma ou mot de passe local). Le code de sécurité
/// O'Passage reste vérifié par le backend et n'est jamais stocké ici.
class BiometricUnlockPage extends ConsumerStatefulWidget {
  const BiometricUnlockPage({super.key});

  @override
  ConsumerState<BiometricUnlockPage> createState() =>
      _BiometricUnlockPageState();
}

class _BiometricUnlockPageState extends ConsumerState<BiometricUnlockPage> {
  String _securityCode = '';
  bool _authenticating = false;
  bool _checkingCode = false;
  bool _biometricAvailable = false;
  bool _biometricEnabled = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _prepareBiometric());
  }

  Future<void> _prepareBiometric() async {
    final service = ref.read(biometricServiceProvider);
    final available = await service.isAvailable();
    final enabled = await service.isEnabled();
    if (!mounted) return;
    setState(() {
      _biometricAvailable = available;
      _biometricEnabled = available && enabled;
    });
    if (_biometricEnabled) await _authenticateBiometric();
  }

  Future<void> _authenticateBiometric() async {
    if (_authenticating) return;
    setState(() {
      _authenticating = true;
      _error = null;
    });
    final success = await ref.read(biometricServiceProvider).authenticate();
    if (!mounted) return;
    setState(() => _authenticating = false);
    if (success) {
      if (!_biometricEnabled) {
        await ref.read(biometricServiceProvider).enable();
        if (!mounted) return;
        setState(() => _biometricEnabled = true);
      }
      await _openHome();
    } else {
      setState(() => _error =
          'Vérification du téléphone annulée ou indisponible. Utilise ton code.');
    }
  }

  void _appendDigit(int digit) {
    if (_checkingCode || _securityCode.length == 4) return;
    setState(() {
      _securityCode += digit.toString();
      _error = null;
    });
    if (_securityCode.length == 4) _unlockWithCode();
  }

  void _removeDigit() {
    if (_checkingCode || _securityCode.isEmpty) return;
    setState(() {
      _securityCode = _securityCode.substring(0, _securityCode.length - 1);
      _error = null;
    });
  }

  Future<void> _unlockWithCode() async {
    if (_checkingCode) return;
    if (!RegExp(r'^\d{4}$').hasMatch(_securityCode)) {
      setState(() => _error = 'Saisis les 4 chiffres de ton code de sécurité.');
      return;
    }
    final code = _securityCode;
    setState(() {
      _checkingCode = true;
      _error = null;
    });
    try {
      await ref.read(authRepositoryProvider).unlockApplication(code);
      if (mounted) await _openHome();
    } catch (error) {
      if (mounted) {
        setState(() {
          _securityCode = '';
          _error = error.toString().replaceFirst('Exception: ', '');
        });
      }
    } finally {
      if (mounted) setState(() => _checkingCode = false);
    }
  }

  Future<void> _unlockWithLegacyPassword() async {
    final controller = TextEditingController();
    final password = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Ancien mot de passe'),
        content: TextField(
          controller: controller,
          autofocus: true,
          obscureText: true,
          keyboardType: TextInputType.visiblePassword,
          enableSuggestions: false,
          autocorrect: false,
          textInputAction: TextInputAction.done,
          onSubmitted: (value) => Navigator.of(dialogContext).pop(value),
          decoration: const InputDecoration(
            hintText: 'Lettres, chiffres et caractères spéciaux acceptés',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(controller.text),
            child: const Text('Valider'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (!mounted || password == null || password.length < 6) return;

    setState(() {
      _checkingCode = true;
      _error = null;
    });
    try {
      await ref.read(authRepositoryProvider).unlockApplication(password);
      if (mounted) await _openHome();
    } catch (error) {
      if (mounted) {
        setState(
            () => _error = error.toString().replaceFirst('Exception: ', ''));
      }
    } finally {
      if (mounted) setState(() => _checkingCode = false);
    }
  }

  Future<void> _openHome() async {
    final user = ref.read(sessionManagerProvider).currentUser;
    if (mounted) setState(() => _checkingCode = true);
    await preloadOpasseurPremium(ref, user);
    if (!mounted) return;
    context.go(homeRouteFor(user));
  }

  Future<void> _resetCode() async {
    if (mounted) context.push(AppRoutes.forgotPassword);
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final compact = media.size.height < 680 || media.size.width < 360;
    final user = ref.read(sessionManagerProvider).currentUser;
    final savedName = (user?.firstName ?? '').trim();
    final displayName = savedName.isNotEmpty ? savedName : 'toi';
    final profilePhotoUrl = ImageUrl.resolve(user?.profilePhotoUrl);

    return Scaffold(
      backgroundColor: AppColors.primary,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              compact ? 22 : 34,
              compact ? 16 : 28,
              compact ? 22 : 34,
              compact ? 14 : 24,
            ),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight - 2),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: () => context.push(AppRoutes.contactUs),
                      icon: const Icon(Icons.support_agent_rounded),
                      label: const Text('Service client'),
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.accent,
                      ),
                    ),
                  ),
                  _ProfileAvatar(
                    radius: compact ? 40 : 48,
                    photoUrl: profilePhotoUrl,
                    initial: displayName.characters.first.toUpperCase(),
                  ),
                  Column(
                    children: [
                      Text(
                        'Bonjour $displayName',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AppColors.accent,
                          fontSize: compact ? 25 : 30,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Déverrouille avec ton téléphone ou entre ton code de sécurité',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppColors.accent, fontSize: 15),
                      ),
                    ],
                  ),
                  _CodeDots(length: _securityCode.length),
                  if (_error != null)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Text(
                        _error!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    )
                  else if (_checkingCode)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 4),
                      child: SizedBox.square(
                        dimension: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.accent,
                        ),
                      ),
                    ),
                  SizedBox(
                    width: compact ? 270 : 320,
                    child: Column(
                      children: [
                        for (final row in const [
                          [1, 2, 3],
                          [4, 5, 6],
                          [7, 8, 9],
                        ])
                          _KeypadRow(
                            compact: compact,
                            children: row
                                .map((digit) => _DigitKey(
                                      digit: digit,
                                      onTap: () => _appendDigit(digit),
                                    ))
                                .toList(),
                          ),
                        _KeypadRow(
                          compact: compact,
                          children: [
                            _ActionKey(
                              icon: Icons.fingerprint_rounded,
                              enabled: _biometricAvailable && !_authenticating,
                              loading: _authenticating,
                              onTap: _authenticateBiometric,
                            ),
                            _DigitKey(digit: 0, onTap: () => _appendDigit(0)),
                            _ActionKey(
                              icon: Icons.backspace_outlined,
                              enabled: _securityCode.isNotEmpty,
                              onTap: _removeDigit,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: _checkingCode ? null : _unlockWithLegacyPassword,
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.white70,
                    ),
                    child: const Text(
                      'J’utilise encore mon ancien mot de passe',
                    ),
                  ),
                  TextButton(
                    onPressed: _checkingCode ? null : _resetCode,
                    style:
                        TextButton.styleFrom(foregroundColor: AppColors.accent),
                    child: const Text(
                      'Code oublié ? Je le réinitialise ici',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ProfileAvatar extends StatelessWidget {
  final double radius;
  final String? photoUrl;
  final String initial;

  const _ProfileAvatar({
    required this.radius,
    required this.photoUrl,
    required this.initial,
  });

  @override
  Widget build(BuildContext context) => CircleAvatar(
        radius: radius,
        backgroundColor: AppColors.white,
        child: ClipOval(
          child: SizedBox.square(
            dimension: radius * 2,
            child: photoUrl == null
                ? _initial()
                : Image.network(
                    photoUrl!,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => _initial(),
                  ),
          ),
        ),
      );

  Widget _initial() => Center(
        child: Text(
          initial,
          style: TextStyle(
            color: AppColors.primary,
            fontSize: radius * 0.75,
            fontWeight: FontWeight.w900,
          ),
        ),
      );
}

class _CodeDots extends StatelessWidget {
  final int length;

  const _CodeDots({required this.length});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(
        4,
        (index) => AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          width: 22,
          height: 22,
          margin: const EdgeInsets.symmetric(horizontal: 13),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: index < length
                ? AppColors.accent
                : Colors.white.withValues(alpha: .72),
          ),
        ),
      ),
    );
  }
}

class _KeypadRow extends StatelessWidget {
  final bool compact;
  final List<Widget> children;

  const _KeypadRow({required this.compact, required this.children});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: compact ? 62 : 76,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: children
            .map((child) => SizedBox(width: 72, child: Center(child: child)))
            .toList(),
      ),
    );
  }
}

class _DigitKey extends StatelessWidget {
  final int digit;
  final VoidCallback onTap;

  const _DigitKey({required this.digit, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkResponse(
      onTap: onTap,
      radius: 32,
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Text(
          '$digit',
          style: const TextStyle(
            color: AppColors.accent,
            fontSize: 38,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }
}

class _ActionKey extends StatelessWidget {
  final IconData icon;
  final bool enabled;
  final bool loading;
  final VoidCallback onTap;

  const _ActionKey({
    required this.icon,
    required this.enabled,
    required this.onTap,
    this.loading = false,
  });

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const SizedBox.square(
        dimension: 28,
        child: CircularProgressIndicator(
          strokeWidth: 2,
          color: AppColors.accent,
        ),
      );
    }
    return IconButton(
      onPressed: enabled ? onTap : null,
      icon: Icon(icon, size: 42),
      color: AppColors.accent,
      disabledColor: Colors.white24,
    );
  }
}
