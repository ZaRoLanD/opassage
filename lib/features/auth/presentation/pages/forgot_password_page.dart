import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:opassage/core/router/app_router.dart';
import 'package:opassage/core/theme/app_theme.dart';
import 'package:opassage/core/utils/toast_service.dart';
import 'package:opassage/core/widgets/detail_back_handler.dart';
import 'package:opassage/features/auth/domain/models/password_reset_challenge.dart';
import 'package:opassage/features/auth/presentation/providers/auth_notifier.dart';
import 'package:opassage/features/auth/presentation/widgets/auth_hero_carousel.dart';

enum _ResetStep { contact, otp, newCode }

class ForgotPasswordPage extends ConsumerStatefulWidget {
  const ForgotPasswordPage({super.key});

  @override
  ConsumerState<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends ConsumerState<ForgotPasswordPage> {
  final _identifierController = TextEditingController();
  final _otpController = TextEditingController();
  final _newCodeController = TextEditingController();
  final _confirmCodeController = TextEditingController();

  _ResetStep _step = _ResetStep.contact;
  bool _useEmail = true;
  bool _loading = false;
  bool _sendingCode = false;
  int _resendSeconds = 0;
  Timer? _resendTimer;
  PasswordResetChallenge? _challenge;
  String? _resetToken;
  String? _error;

  @override
  void dispose() {
    _resendTimer?.cancel();
    _identifierController.dispose();
    _otpController.dispose();
    _newCodeController.dispose();
    _confirmCodeController.dispose();
    super.dispose();
  }

  String get _channel => _useEmail ? 'EMAIL_OTP' : 'PHONE_OTP';

  Future<void> _requestCode() async {
    final identifier = _identifierController.text.trim();
    if (_useEmail &&
        !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(identifier)) {
      setState(() => _error = 'Entre une adresse email valide');
      return;
    }
    if (!_useEmail && identifier.replaceAll(RegExp(r'\D'), '').length < 8) {
      setState(() => _error = 'Entre un numéro de téléphone valide');
      return;
    }

    _resendTimer?.cancel();
    setState(() {
      _step = _ResetStep.otp;
      _sendingCode = true;
      _challenge = null;
      _error = null;
    });
    try {
      final challenge =
          await ref.read(authRepositoryProvider).requestPasswordReset(
                identifier: identifier,
                channel: _channel,
              );
      if (!mounted) return;
      setState(() {
        _challenge = challenge;
        _sendingCode = false;
      });
      _startResendCountdown();
      ToastService.success(
        context,
        _useEmail
            ? 'Code envoyé. Vérifie aussi tes spams.'
            : 'Code envoyé sur WhatsApp.',
      );
    } catch (exception) {
      if (!mounted) return;
      setState(() {
        _sendingCode = false;
        _error = exception.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  void _startResendCountdown() {
    _resendTimer?.cancel();
    setState(() => _resendSeconds = 60);
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted || _resendSeconds <= 1) {
        timer.cancel();
        if (mounted) setState(() => _resendSeconds = 0);
        return;
      }
      setState(() => _resendSeconds--);
    });
  }

  Future<void> _verifyCode() async {
    if (_otpController.text.length != 4 || _challenge == null) {
      setState(() => _error = 'Entre les 4 chiffres reçus');
      return;
    }
    await _run(() async {
      final result =
          await ref.read(authRepositoryProvider).verifyPasswordResetCode(
                challengeId: _challenge!.challengeId,
                code: _otpController.text,
              );
      if (result.resetToken == null || result.resetToken!.isEmpty) {
        throw Exception('Vérification incomplète. Recommence la procédure.');
      }
      _resetToken = result.resetToken;
      if (mounted) setState(() => _step = _ResetStep.newCode);
    });
  }

  Future<void> _saveNewCode() async {
    final code = _newCodeController.text;
    if (!RegExp(r'^\d{4}$').hasMatch(code)) {
      setState(() => _error = 'Le code de sécurité doit contenir 4 chiffres');
      return;
    }
    if (code != _confirmCodeController.text) {
      setState(() => _error = 'Les deux codes ne correspondent pas');
      return;
    }
    if (_resetToken == null) {
      setState(() => _error = 'La vérification a expiré. Recommence.');
      return;
    }
    await _run(() async {
      final user =
          await ref.read(authNotifierProvider.notifier).resetPasswordAndLogin(
                resetToken: _resetToken!,
                newPassword: code,
              );
      if (!mounted) return;
      ToastService.success(
        context,
        'Ton code de sécurité a été modifié. Tu es connecté.',
      );
      context.go(homeRouteFor(user));
    });
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await action();
    } catch (exception) {
      if (!mounted) return;
      setState(() {
        _error = exception.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final compact = media.size.height < 720 || media.size.width < 360;
    final heroHeight = media.size.height * (compact ? .34 : .4);

    return DetailBackHandler(
      fallbackRoute: AppRoutes.login,
      child: Scaffold(
        backgroundColor: const Color(0xFFF9F7FF),
        resizeToAvoidBottomInset: true,
        body: Stack(
          children: [
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: heroHeight,
              child: const AuthHeroCarousel(),
            ),
            Positioned.fill(
              bottom: media.size.height - heroHeight,
              child: const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.black12, Colors.black54],
                  ),
                ),
              ),
            ),
            Positioned(
              top: media.padding.top + 4,
              left: 8,
              child: IconButton(
                onPressed: () => context.goBack(AppRoutes.login),
                icon: const Icon(Icons.arrow_back, color: AppColors.accent),
              ),
            ),
            Positioned(
              top: media.padding.top + (compact ? 44 : 62),
              left: -8,
              child: AuthBrandLogo(compact: compact),
            ),
            Positioned(
              top: heroHeight - 28,
              left: 0,
              right: 0,
              bottom: 0,
              child: Container(
                decoration: const BoxDecoration(
                  color: Color(0xFFF9F7FF),
                  borderRadius: BorderRadius.vertical(top: Radius.circular(36)),
                ),
                child: SingleChildScrollView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: EdgeInsets.fromLTRB(
                    compact ? 18 : 24,
                    compact ? 20 : 28,
                    compact ? 18 : 24,
                    media.viewInsets.bottom + 20,
                  ),
                  child: _content(compact),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _content(bool compact) {
    final otpUnavailable =
        _step == _ResetStep.otp && (_sendingCode || _challenge == null);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          _title,
          style: TextStyle(
            color: AppColors.primary,
            fontSize: compact ? 24 : 30,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 8),
        Text(_description, style: const TextStyle(fontSize: 14, height: 1.35)),
        SizedBox(height: compact ? 14 : 20),
        if (_step == _ResetStep.contact) ..._contactFields(),
        if (_step == _ResetStep.otp) ..._otpFields(),
        if (_step == _ResetStep.newCode) ..._newCodeFields(),
        if (_error != null) ...[
          const SizedBox(height: 10),
          Text(_error!, style: const TextStyle(color: Colors.red)),
        ],
        SizedBox(height: compact ? 14 : 20),
        SizedBox(
          width: double.infinity,
          height: 52,
          child: ElevatedButton(
            onPressed: _loading || otpUnavailable ? null : _primaryAction,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: AppColors.accent,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            child: _loading
                ? const CircularProgressIndicator(color: AppColors.accent)
                : Text(_buttonLabel, style: AppTextStyles.buttonText),
          ),
        ),
        if (_step == _ResetStep.otp)
          Center(
            child: TextButton(
              onPressed: _loading || _sendingCode || _resendSeconds > 0
                  ? null
                  : _requestCode,
              child: Text(
                _sendingCode
                    ? 'Envoi du code en cours…'
                    : _resendSeconds > 0
                        ? 'Renvoyer le code dans $_resendSeconds s'
                        : 'Renvoyer le code',
              ),
            ),
          ),
      ],
    );
  }

  List<Widget> _contactFields() => [
        Row(
          children: [
            Expanded(
                child: _channelButton(true, Icons.email_outlined, 'Email')),
            const SizedBox(width: 10),
            Expanded(
              child: _channelButton(
                false,
                Icons.chat_outlined,
                'WhatsApp',
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        _field(
          controller: _identifierController,
          label: _useEmail ? 'Adresse email' : 'Numéro de téléphone',
          hint: _useEmail ? 'exemple@email.com' : '07 07 07 07 07',
          keyboard:
              _useEmail ? TextInputType.emailAddress : TextInputType.phone,
        ),
      ];

  List<Widget> _otpFields() => [
        if (_sendingCode) ...[
          const Row(
            children: [
              SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
              SizedBox(width: 10),
              Expanded(child: Text('Envoi sécurisé du code en cours…')),
            ],
          ),
          const SizedBox(height: 14),
        ],
        _field(
          controller: _otpController,
          label: 'Code reçu',
          hint: '4 chiffres',
          keyboard: TextInputType.number,
          maxLength: 4,
          obscure: true,
        ),
      ];

  List<Widget> _newCodeFields() => [
        _field(
          controller: _newCodeController,
          label: 'Nouveau code de sécurité',
          hint: '4 chiffres',
          keyboard: TextInputType.number,
          maxLength: 4,
          obscure: true,
        ),
        const SizedBox(height: 12),
        _field(
          controller: _confirmCodeController,
          label: 'Confirme le code',
          hint: '4 chiffres',
          keyboard: TextInputType.number,
          maxLength: 4,
          obscure: true,
        ),
      ];

  Widget _channelButton(bool email, IconData icon, String label) {
    final selected = _useEmail == email;
    return OutlinedButton.icon(
      onPressed: () => setState(() {
        _useEmail = email;
        _identifierController.clear();
        _error = null;
      }),
      icon: Icon(icon),
      label: Text(label),
      style: OutlinedButton.styleFrom(
        backgroundColor: selected ? AppColors.primary : Colors.white,
        foregroundColor: selected ? AppColors.accent : AppColors.primary,
        side: const BorderSide(color: AppColors.accent),
        padding: const EdgeInsets.symmetric(vertical: 13),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
    );
  }

  Widget _field({
    required TextEditingController controller,
    required String label,
    required String hint,
    required TextInputType keyboard,
    int? maxLength,
    bool obscure = false,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboard,
      maxLength: maxLength,
      obscureText: obscure,
      inputFormatters: keyboard == TextInputType.number
          ? [FilteringTextInputFormatter.digitsOnly]
          : null,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        counterText: '',
        filled: true,
        fillColor: Colors.white,
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.primary),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.primary, width: 2),
        ),
      ),
    );
  }

  String get _title => switch (_step) {
        _ResetStep.contact => 'Code oublié ?',
        _ResetStep.otp => 'Vérifie ton identité',
        _ResetStep.newCode => 'Crée ton nouveau code',
      };

  String get _description => switch (_step) {
        _ResetStep.contact =>
          'Choisis l’email ou WhatsApp associé à ton compte.',
        _ResetStep.otp => _useEmail
            ? 'Entre le code reçu par email. Vérifie aussi tes spams.'
            : 'Entre le code reçu sur WhatsApp.',
        _ResetStep.newCode =>
          'Choisis les 4 chiffres qui serviront à ouvrir ton compte.',
      };

  String get _buttonLabel => switch (_step) {
        _ResetStep.contact => 'Envoyer le code',
        _ResetStep.otp => 'Vérifier',
        _ResetStep.newCode => 'Enregistrer',
      };

  Future<void> Function() get _primaryAction => switch (_step) {
        _ResetStep.contact => _requestCode,
        _ResetStep.otp => _verifyCode,
        _ResetStep.newCode => _saveNewCode,
      };
}
