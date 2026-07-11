import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:opassage/core/theme/app_theme.dart';
import 'package:opassage/core/utils/toast_service.dart';
import 'package:opassage/features/auth/presentation/providers/auth_notifier.dart';

class ForgotPasswordPage extends ConsumerStatefulWidget {
  const ForgotPasswordPage({super.key});

  @override
  ConsumerState<ForgotPasswordPage> createState() =>
      _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends ConsumerState<ForgotPasswordPage> {
  final _identifierController = TextEditingController();
  final _codeController = TextEditingController();
  final _firebaseTokenController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  _ResetChannel _channel = _ResetChannel.phoneOtp;
  bool _codeSent = false;
  bool _loading = false;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  String? _identifierError;
  String? _codeError;
  String? _passwordError;
  String? _confirmPasswordError;

  @override
  void initState() {
    super.initState();
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
      ),
    );
  }

  @override
  void dispose() {
    _identifierController.dispose();
    _codeController.dispose();
    _firebaseTokenController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _requestCode() async {
    final identifier = _identifierController.text.trim();
    if (identifier.isEmpty) {
      setState(() => _identifierError = 'Ce champ est obligatoire');
      return;
    }

    setState(() {
      _loading = true;
      _identifierError = null;
    });

    try {
      await ref
          .read(authRepositoryProvider)
          .requestPasswordReset(identifier: identifier, channel: _channel.apiValue);
      if (!mounted) return;
      setState(() => _codeSent = true);
      ToastService.success(
        context,
        _channel == _ResetChannel.phoneOtp
            ? 'Si le compte existe, un code a ete envoye'
            : 'Verifie ton email avec Firebase pour continuer',
      );
    } catch (_) {
      if (!mounted) return;
      ToastService.error(context, 'Demande impossible pour le moment');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _resetPassword() async {
    if (!_validateReset()) return;

    setState(() => _loading = true);
    try {
      await ref.read(authRepositoryProvider).resetPassword(
            identifier: _identifierController.text.trim(),
            channel: _channel.apiValue,
            code: _codeController.text.trim(),
            firebaseIdToken: _firebaseTokenController.text.trim(),
            newPassword: _passwordController.text,
          );
      if (!mounted) return;
      ToastService.success(context, 'Mot de passe reinitialise');
      context.pop();
    } catch (_) {
      if (!mounted) return;
      ToastService.error(context, 'Code invalide ou expire');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  bool _validateReset() {
    var valid = true;
    setState(() {
      _codeError = null;
      _passwordError = null;
      _confirmPasswordError = null;
    });

    if (_channel == _ResetChannel.phoneOtp &&
        _codeController.text.trim().isEmpty) {
      setState(() => _codeError = 'Code obligatoire');
      valid = false;
    }
    if (_channel == _ResetChannel.emailFirebase &&
        _firebaseTokenController.text.trim().isEmpty) {
      setState(() => _codeError = 'Verification Firebase obligatoire');
      valid = false;
    }
    if (_passwordController.text.length < 6) {
      setState(() => _passwordError = 'Minimum 6 caracteres');
      valid = false;
    }
    if (_confirmPasswordController.text != _passwordController.text) {
      setState(() => _confirmPasswordError = 'Les mots de passe differents');
      valid = false;
    }
    return valid;
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: const Color(0xFFF9F7FF),
      resizeToAvoidBottomInset: false,
      body: Stack(
        children: [
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: size.height * 0.42,
            child: Image.asset(
              'assets/images/register.jpg',
              fit: BoxFit.cover,
            ),
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: size.height * 0.42,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: const [0.0, 0.5, 1.0],
                  colors: [
                    Colors.black.withValues(alpha: 0.05),
                    Colors.black.withValues(alpha: 0.12),
                    Colors.black.withValues(alpha: 0.42),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            top: MediaQuery.of(context).padding.top + 10,
            left: 12,
            child: IconButton(
              onPressed: () => context.pop(),
              icon: const Icon(Icons.arrow_back, color: AppColors.accent),
            ),
          ),
          Positioned(
            top: MediaQuery.of(context).padding.top + 64,
            left: -8,
            child: Image.asset(
              'assets/images/logo_violet.png',
              width: 270,
              fit: BoxFit.contain,
            ),
          ),
          Positioned(
            top: size.height * 0.42 - 118,
            left: 24,
            right: 24,
            child: const Text(
              'Recupere ton acces\nO\'Passage',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w900,
                color: AppColors.accent,
                height: 1.18,
                shadows: [
                  Shadow(
                    color: Colors.black38,
                    blurRadius: 8,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            top: size.height * 0.42 - 32,
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              decoration: const BoxDecoration(
                color: Color(0xFFF9F7FF),
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(36),
                  topRight: Radius.circular(36),
                ),
              ),
              child: SingleChildScrollView(
                padding: EdgeInsets.only(
                  left: 24,
                  right: 24,
                  top: 28,
                  bottom: MediaQuery.of(context).viewInsets.bottom + 16,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _codeSent
                          ? 'Entre le code recu\net choisis un nouveau mot de passe'
                          : 'Mot de passe oublie,\nentre ton identifiant',
                      style: AppTextStyles.welcomeTitle,
                    ),
                    const SizedBox(height: 16),
                    const Text('Email ou numero de telephone*',
                        style: _labelStyle),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          child: _ChannelButton(
                            label: 'Telephone',
                            selected: _channel == _ResetChannel.phoneOtp,
                            onTap: _codeSent
                                ? null
                                : () => setState(
                                      () => _channel = _ResetChannel.phoneOtp,
                                    ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _ChannelButton(
                            label: 'Email',
                            selected: _channel == _ResetChannel.emailFirebase,
                            onTap: _codeSent
                                ? null
                                : () => setState(
                                      () =>
                                          _channel = _ResetChannel.emailFirebase,
                                    ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _InputField(
                      controller: _identifierController,
                      hintText: _channel == _ResetChannel.phoneOtp
                          ? '07 07 07 07 07'
                          : 'jeanclaude@gmail.com',
                      keyboardType: TextInputType.emailAddress,
                      errorText: _identifierError,
                      enabled: !_codeSent,
                      onChanged: (_) {
                        if (_identifierError != null) {
                          setState(() => _identifierError = null);
                        }
                      },
                    ),
                    if (_codeSent) ...[
                      const SizedBox(height: 12),
                      Text(
                        _channel == _ResetChannel.phoneOtp
                            ? 'Code de verification*'
                            : 'Token Firebase email*',
                        style: _labelStyle,
                      ),
                      const SizedBox(height: 6),
                      _InputField(
                        controller: _channel == _ResetChannel.phoneOtp
                            ? _codeController
                            : _firebaseTokenController,
                        hintText: _channel == _ResetChannel.phoneOtp
                            ? '123456'
                            : 'Token Firebase verifie',
                        keyboardType: _channel == _ResetChannel.phoneOtp
                            ? TextInputType.number
                            : TextInputType.text,
                        errorText: _codeError,
                        onChanged: (_) {
                          if (_codeError != null) {
                            setState(() => _codeError = null);
                          }
                        },
                      ),
                      const SizedBox(height: 12),
                      const Text('Nouveau mot de passe*', style: _labelStyle),
                      const SizedBox(height: 6),
                      _InputField(
                        controller: _passwordController,
                        hintText: '••••••••',
                        obscureText: _obscurePassword,
                        errorText: _passwordError,
                        onChanged: (_) {
                          if (_passwordError != null) {
                            setState(() => _passwordError = null);
                          }
                        },
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscurePassword
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                            color: AppColors.grey,
                          ),
                          onPressed: () => setState(
                            () => _obscurePassword = !_obscurePassword,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Text('Confirmer le mot de passe*',
                          style: _labelStyle),
                      const SizedBox(height: 6),
                      _InputField(
                        controller: _confirmPasswordController,
                        hintText: '••••••••',
                        obscureText: _obscureConfirmPassword,
                        errorText: _confirmPasswordError,
                        onChanged: (_) {
                          if (_confirmPasswordError != null) {
                            setState(() => _confirmPasswordError = null);
                          }
                        },
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscureConfirmPassword
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                            color: AppColors.grey,
                          ),
                          onPressed: () => setState(
                            () => _obscureConfirmPassword =
                                !_obscureConfirmPassword,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton(
                        onPressed: _loading
                            ? null
                            : (_codeSent ? _resetPassword : _requestCode),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: AppColors.accent,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          elevation: 0,
                        ),
                        child: _loading
                            ? const SizedBox(
                                height: 24,
                                width: 24,
                                child: CircularProgressIndicator(
                                  strokeWidth: 3,
                                  color: Colors.white,
                                ),
                              )
                            : Text(
                                _codeSent ? 'Reinitialiser' : 'Recevoir le code',
                                style: AppTextStyles.buttonText,
                              ),
                      ),
                    ),
                    if (_codeSent) ...[
                      const SizedBox(height: 8),
                      Center(
                        child: TextButton(
                          onPressed: _loading ? null : _requestCode,
                          child: Text(
                              _channel == _ResetChannel.phoneOtp
                                  ? 'Renvoyer le code'
                                  : 'Relancer la verification',
                            style: const TextStyle(
                              color: AppColors.primary,
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              decoration: TextDecoration.underline,
                              decorationColor: AppColors.primary,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _InputField extends StatelessWidget {
  final TextEditingController controller;
  final String hintText;
  final bool obscureText;
  final bool enabled;
  final TextInputType keyboardType;
  final Widget? suffixIcon;
  final String? errorText;
  final ValueChanged<String>? onChanged;

  const _InputField({
    required this.controller,
    required this.hintText,
    this.obscureText = false,
    this.enabled = true,
    this.keyboardType = TextInputType.text,
    this.suffixIcon,
    this.errorText,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          decoration: BoxDecoration(
            color: enabled ? AppColors.white : AppColors.white.withValues(alpha: 0.65),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: errorText != null ? Colors.red : AppColors.primary,
              width: 1.2,
            ),
          ),
          child: TextField(
            controller: controller,
            enabled: enabled,
            obscureText: obscureText,
            keyboardType: keyboardType,
            onChanged: onChanged,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
            decoration: InputDecoration(
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 14,
              ),
              hintText: hintText,
              hintStyle: const TextStyle(
                color: AppColors.grey,
                fontSize: 13,
                fontWeight: FontWeight.w400,
              ),
              suffixIcon: suffixIcon,
            ),
          ),
        ),
        if (errorText != null)
          Padding(
            padding: const EdgeInsets.only(top: 4, left: 4),
            child: Text(
              errorText!,
              style: const TextStyle(color: Colors.red, fontSize: 12),
            ),
          ),
      ],
    );
  }
}

const _labelStyle = TextStyle(
  fontSize: 15,
  fontWeight: FontWeight.w700,
  color: AppColors.textPrimary,
);

enum _ResetChannel {
  phoneOtp('PHONE_OTP'),
  emailFirebase('EMAIL_FIREBASE');

  const _ResetChannel(this.apiValue);

  final String apiValue;
}

class _ChannelButton extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback? onTap;

  const _ChannelButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        backgroundColor: selected ? AppColors.primary : AppColors.white,
        foregroundColor: selected ? AppColors.accent : AppColors.primary,
        side: const BorderSide(color: AppColors.primary, width: 1.2),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      child: Text(
        label,
        style: const TextStyle(fontWeight: FontWeight.w900),
      ),
    );
  }
}
