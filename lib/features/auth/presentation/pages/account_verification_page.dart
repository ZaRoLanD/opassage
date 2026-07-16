import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:opassage/core/router/app_router.dart';
import 'package:opassage/core/theme/app_theme.dart';
import 'package:opassage/features/auth/presentation/providers/auth_notifier.dart';
import 'package:opassage/features/auth/presentation/providers/auth_state.dart';

class AccountVerificationPage extends ConsumerStatefulWidget {
  const AccountVerificationPage({super.key});

  @override
  ConsumerState<AccountVerificationPage> createState() =>
      _AccountVerificationPageState();
}

class _AccountVerificationPageState
    extends ConsumerState<AccountVerificationPage> {
  final _otpController = TextEditingController();
  String? _phoneVerificationId;
  String? _phoneMessage;
  bool _phoneCodeSent = false;
  bool _phoneSending = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(
      () => ref.read(authNotifierProvider.notifier).refreshVerificationStatus(),
    );
  }

  @override
  void dispose() {
    _otpController.dispose();
    super.dispose();
  }

  Future<void> _sendFirebasePhoneCode(String? phoneNumber) async {
    if (phoneNumber == null || phoneNumber.trim().isEmpty) {
      setState(() => _phoneMessage = 'Aucun numéro renseigné');
      return;
    }

    setState(() {
      _phoneSending = true;
      _phoneMessage = null;
    });

    try {
      await ref.read(firebasePhoneAuthServiceProvider).sendCode(
            phoneNumber: phoneNumber,
            onCodeSent: (verificationId) {
              if (!mounted) return;
              setState(() {
                _phoneVerificationId = verificationId;
                _phoneCodeSent = true;
                _phoneSending = false;
                _phoneMessage = 'Code SMS envoyé';
              });
            },
            onAutoVerified: (firebaseIdToken) {
              ref
                  .read(authNotifierProvider.notifier)
                  .confirmFirebasePhone(firebaseIdToken);
            },
            onError: (message) {
              if (!mounted) return;
              setState(() {
                _phoneSending = false;
                _phoneMessage = message;
              });
            },
          );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _phoneSending = false;
        _phoneMessage = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  Future<void> _verifyFirebasePhoneCode() async {
    final verificationId = _phoneVerificationId;
    final code = _otpController.text.trim();
    if (verificationId == null || verificationId.isEmpty) {
      setState(() => _phoneMessage = 'Demande d’abord un code SMS');
      return;
    }
    if (code.length < 6) {
      setState(() => _phoneMessage = 'Saisis le code SMS à 6 chiffres');
      return;
    }

    setState(() {
      _phoneSending = true;
      _phoneMessage = null;
    });

    try {
      final firebaseIdToken =
          await ref.read(firebasePhoneAuthServiceProvider).verifyCode(
                verificationId: verificationId,
                smsCode: code,
              );
      await ref
          .read(authNotifierProvider.notifier)
          .confirmFirebasePhone(firebaseIdToken);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _phoneSending = false;
        _phoneMessage = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authNotifierProvider);
    final user = authState.whenOrNull(authenticated: (user) => user);
    final isLoading =
        authState.maybeWhen(loading: () => true, orElse: () => false);
    final failure = authState.whenOrNull(failure: (message) => message);

    ref.listen<AuthState>(authNotifierProvider, (_, next) {
      next.whenOrNull(
        authenticated: (user) {
          if (user.isVerified) {
            context.go(homeRouteFor(user));
          }
        },
      );
    });

    return Scaffold(
      backgroundColor: const Color(0xFFF9F7FF),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Image.asset(
                'assets/images/logo_jaune.png',
                width: 220,
                fit: BoxFit.contain,
              ),
              const SizedBox(height: 44),
              const Text(
                'Vérifie ton compte',
                style: TextStyle(
                  color: AppColors.primary,
                  fontSize: 32,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'Confirme ton email et ton numéro par SMS Firebase pour finaliser ton accès.',
                style: TextStyle(
                  color: AppColors.primary,
                  fontSize: 17,
                  height: 1.3,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 34),
              _VerificationStepCard(
                title: 'Email Firebase',
                subtitle: user?.email.isNotEmpty == true
                    ? user!.email
                    : 'Aucun email renseigné',
                verified: user?.emailVerified ?? false,
                actionLabel: 'J’ai vérifié mon email',
                isLoading: isLoading,
                onPressed: () => ref
                    .read(authNotifierProvider.notifier)
                    .confirmFirebaseEmail(),
              ),
              const SizedBox(height: 18),
              _VerificationStepCard(
                title: 'SMS Firebase',
                subtitle: user?.phoneNumber?.isNotEmpty == true
                    ? user!.phoneNumber!
                    : 'Aucun numéro renseigné',
                verified: user?.phoneVerified ?? false,
                actionLabel:
                    _phoneCodeSent ? 'Renvoyer le SMS' : 'Recevoir le SMS',
                isLoading: isLoading || _phoneSending,
                onPressed: () => _sendFirebasePhoneCode(user?.phoneNumber),
                child: (user?.phoneVerified ?? false)
                    ? null
                    : Column(
                        children: [
                          const SizedBox(height: 16),
                          TextField(
                            controller: _otpController,
                            keyboardType: TextInputType.number,
                            maxLength: 6,
                            decoration: InputDecoration(
                              counterText: '',
                              hintText: 'Code SMS',
                              filled: true,
                              fillColor: Colors.white,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: const BorderSide(
                                  color: AppColors.primary,
                                  width: 2,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          SizedBox(
                            width: double.infinity,
                            height: 48,
                            child: ElevatedButton(
                              onPressed:
                                  isLoading ? null : _verifyFirebasePhoneCode,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                foregroundColor: AppColors.accent,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              child: const Text(
                                'Valider le SMS',
                                style: TextStyle(fontWeight: FontWeight.w900),
                              ),
                            ),
                          ),
                          if (_phoneMessage != null) ...[
                            const SizedBox(height: 10),
                            Text(
                              _phoneMessage!,
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ],
                      ),
              ),
              if (failure != null) ...[
                const SizedBox(height: 18),
                Text(
                  failure,
                  style: const TextStyle(
                    color: Color(0xFFE90B2F),
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
              const SizedBox(height: 28),
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: user?.isVerified == true
                      ? () => context.go(homeRouteFor(user))
                      : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: AppColors.accent,
                    disabledBackgroundColor:
                        AppColors.primary.withValues(alpha: 0.35),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: const Text(
                    'Continuer',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Firebase enverra un SMS au numéro associé à ton compte.',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 13,
                  height: 1.3,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _VerificationStepCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool verified;
  final String actionLabel;
  final bool isLoading;
  final VoidCallback onPressed;
  final Widget? child;

  const _VerificationStepCard({
    required this.title,
    required this.subtitle,
    required this.verified,
    required this.actionLabel,
    required this.isLoading,
    required this.onPressed,
    this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.primary, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                verified ? Icons.verified_rounded : Icons.pending_outlined,
                color: verified ? const Color(0xFF2E7D32) : AppColors.primary,
                size: 30,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (!verified) ...[
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 46,
              child: OutlinedButton(
                onPressed: isLoading ? null : onPressed,
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  side: const BorderSide(color: AppColors.primary, width: 1.5),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: Text(
                  actionLabel,
                  style: const TextStyle(fontWeight: FontWeight.w900),
                ),
              ),
            ),
          ],
          if (child != null) child!,
        ],
      ),
    );
  }
}
