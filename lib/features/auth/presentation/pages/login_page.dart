import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl_phone_field/intl_phone_field.dart';
import 'package:opassage/core/router/app_router.dart';
import 'package:opassage/core/theme/app_theme.dart';
import 'package:opassage/features/auth/presentation/providers/auth_notifier.dart';
import 'package:opassage/features/auth/presentation/providers/auth_state.dart';
import 'package:opassage/core/utils/toast_service.dart';

class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key});

  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  final _identifierController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  _LoginMethod _loginMethod = _LoginMethod.email;
  String _completePhoneNumber = '';
  bool _obscurePassword = true;
  String? _identifierError;
  String? _passwordError;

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
    _phoneController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  bool _validate() {
    bool valid = true;
    if (_loginMethod == _LoginMethod.email) {
      final email = _identifierController.text.trim();
      if (email.isEmpty) {
        setState(() => _identifierError = 'Ce champ est obligatoire');
        valid = false;
      } else if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
        setState(() => _identifierError = 'Adresse email invalide');
        valid = false;
      } else {
        setState(() => _identifierError = null);
      }
    } else if (!RegExp(r'^\+[1-9]\d{7,14}$').hasMatch(_completePhoneNumber)) {
      setState(() => _identifierError = 'Numéro de téléphone invalide');
      valid = false;
    } else {
      setState(() => _identifierError = null);
    }
    if (_passwordController.text.isEmpty) {
      setState(() => _passwordError = 'Ce champ est obligatoire');
      valid = false;
    } else if (_passwordController.text.length < 6) {
      setState(() => _passwordError = 'Minimum 6 caractères');
      valid = false;
    } else {
      setState(() => _passwordError = null);
    }
    return valid;
  }

  Future<void> _submit() async {
    if (!_validate()) return;
    final identifier = _loginMethod == _LoginMethod.email
        ? _identifierController.text.trim().toLowerCase()
        : _completePhoneNumber;
    await ref.read(authNotifierProvider.notifier).login(
          identifier: identifier,
          password: _passwordController.text,
        );
  }

  void _selectLoginMethod(_LoginMethod method) {
    if (_loginMethod == method) return;
    setState(() {
      _loginMethod = method;
      _identifierError = null;
    });
  }

  // Style commun pour les labels et liens
  static const _labelStyle = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w700,
    color: AppColors.textPrimary,
  );

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authNotifierProvider);
    final size = MediaQuery.of(context).size;

    ref.listen<AuthState>(authNotifierProvider, (_, next) {
      // LoginPage reste montée sous la pile d'inscription (poussée via
      // context.push) : sans ce garde, son listener réagit aussi quand
      // c'est register() — pas login() — qui vient d'authentifier
      // l'utilisateur, affichant "Connexion réussie" avant toute
      // vérification OTP.
      if (!(ModalRoute.of(context)?.isCurrent ?? true)) return;
      next.whenOrNull(
        authenticated: (user) {
          ToastService.success(context, 'Connexion réussie');
          context.go(user.isVerified
              ? homeRouteFor(user)
              : AppRoutes.accountVerification);
        },
      );
    });

    return Scaffold(
      backgroundColor: const Color(0xFFF9F7FF),
      resizeToAvoidBottomInset: false,
      body: Stack(
        children: [
          // ── Image plein écran ─────────────────────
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

          // ── Overlay dégradé ───────────────────────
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

          // ── Logo ──────────────────────────────────
          Positioned(
            top: MediaQuery.of(context).padding.top + 64,
            left: -8,
            child: Image.asset(
              'assets/images/logo_violet.png',
              width: 270,
              fit: BoxFit.contain,
            ),
          ),

          // ── Texte accroche ────────────────────────
          Positioned(
            top: size.height * 0.42 - 132,
            left: 24,
            right: 24,
            child: const Text(
              "Profite d'offres et d'avantages\npour toi seul sur ton appli sans\njahin taper poto !",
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

          // ── Panel formulaire ──────────────────────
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
                    // Titre
                    const Text(
                      'Bienvenue,\nConnecte-toi à ton compte',
                      style: AppTextStyles.welcomeTitle,
                    ),
                    const SizedBox(height: 16),

                    // ── Identifiant ───────────────────
                    SizedBox(
                      width: double.infinity,
                      child: SegmentedButton<_LoginMethod>(
                        segments: const [
                          ButtonSegment(
                            value: _LoginMethod.email,
                            label: Text('Email'),
                            icon: Icon(Icons.email_outlined),
                          ),
                          ButtonSegment(
                            value: _LoginMethod.phone,
                            label: Text('Téléphone'),
                            icon: Icon(Icons.phone_outlined),
                          ),
                        ],
                        selected: {_loginMethod},
                        showSelectedIcon: false,
                        onSelectionChanged: (selection) {
                          _selectLoginMethod(selection.first);
                        },
                        style: ButtonStyle(
                          foregroundColor: WidgetStateProperty.resolveWith(
                            (states) => states.contains(WidgetState.selected)
                                ? AppColors.white
                                : AppColors.primary,
                          ),
                          backgroundColor: WidgetStateProperty.resolveWith(
                            (states) => states.contains(WidgetState.selected)
                                ? AppColors.primary
                                : AppColors.white,
                          ),
                          side: WidgetStateProperty.all(
                            const BorderSide(color: AppColors.primary),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _loginMethod == _LoginMethod.email
                          ? 'Adresse email*'
                          : 'Numéro de téléphone*',
                      style: _labelStyle,
                    ),
                    const SizedBox(height: 6),
                    if (_loginMethod == _LoginMethod.email)
                      _InputField(
                        controller: _identifierController,
                        hintText: 'jeanclaude@gmail.com',
                        keyboardType: TextInputType.emailAddress,
                        errorText: _identifierError,
                        onChanged: (_) {
                          if (_identifierError != null) {
                            setState(() => _identifierError = null);
                          }
                        },
                      )
                    else
                      IntlPhoneField(
                        controller: _phoneController,
                        initialCountryCode: 'CI',
                        languageCode: 'fr',
                        disableLengthCheck: true,
                        keyboardType: TextInputType.phone,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                        decoration: InputDecoration(
                          hintText: '07 07 07 07 07',
                          hintStyle: const TextStyle(
                            color: AppColors.grey,
                            fontSize: 13,
                            fontWeight: FontWeight.w400,
                          ),
                          errorText: _identifierError,
                          filled: true,
                          fillColor: AppColors.white,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(
                              color: AppColors.primary,
                              width: 1.2,
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(
                              color: AppColors.primary,
                              width: 1.6,
                            ),
                          ),
                          errorBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: Colors.red),
                          ),
                          focusedErrorBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: Colors.red),
                          ),
                        ),
                        onChanged: (phone) {
                          _completePhoneNumber = phone.number.trim().isEmpty
                              ? ''
                              : phone.completeNumber.replaceAll(
                                  RegExp(r'[\s().-]'),
                                  '',
                                );
                          if (_identifierError != null) {
                            setState(() => _identifierError = null);
                          }
                        },
                      ),

                    const SizedBox(height: 12),

                    // ── Mot de passe ──────────────────
                    const Text('Mot de passe*', style: _labelStyle),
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

                    // ── Mot de passe oublié ───────────
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () => context.push(AppRoutes.forgotPassword),
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 0,
                            vertical: 4,
                          ),
                        ),
                        child: const Text(
                          'Mot de passe oublié ?',
                          style: TextStyle(
                            color: AppColors.primary,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            decoration: TextDecoration.underline,
                            decorationColor: AppColors.primary,
                          ),
                        ),
                      ),
                    ),

                    // ── Erreur API ────────────────────
                    authState.maybeWhen(
                      failure: (msg) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Text(
                          msg,
                          style: const TextStyle(
                            color: Colors.red,
                            fontSize: 13,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                      orElse: () => const SizedBox(height: 4),
                    ),

                    // ── Bouton Suivant ────────────────
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton(
                        onPressed: authState.maybeWhen(
                          loading: () => null,
                          orElse: () => _submit,
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: AppColors.accent,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          elevation: 0,
                        ),
                        child: authState.maybeWhen(
                          loading: () => const SizedBox(
                            height: 24,
                            width: 24,
                            child: CircularProgressIndicator(
                              strokeWidth: 3,
                              color: AppColors.accent,
                            ),
                          ),
                          orElse: () => const Text(
                            'Suivant',
                            style: AppTextStyles.buttonText,
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 16),

                    // ── Sinon + Social ────────────────
                    const Center(
                      child: Text(
                        'Sinon',
                        style: TextStyle(
                          color: AppColors.primary,
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _SocialButton(
                          onTap: () {},
                          child: const Icon(
                            Icons.facebook,
                            color: Color(0xFF1877F2),
                            size: 28,
                          ),
                        ),
                        const SizedBox(width: 16),
                        _SocialButton(
                          onTap: authState.maybeWhen(
                            loading: () => () {},
                            orElse: () => () {
                              ref
                                  .read(authNotifierProvider.notifier)
                                  .loginWithGoogle();
                            },
                          ),
                          child: Image.asset(
                            'assets/images/google-logo.png',
                            width: 28,
                            height: 28,
                            fit: BoxFit.contain,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 20),

                    // ── Lien inscription ──────────────
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text(
                          'Pas encore de compte ? ',
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        GestureDetector(
                          onTap: () => context.push(AppRoutes.registerRole),
                          child: const Text(
                            "S'inscrire",
                            style: TextStyle(
                              color: AppColors.primary,
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              decoration: TextDecoration.underline,
                              decorationColor: AppColors.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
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
  final TextInputType keyboardType;
  final Widget? suffixIcon;
  final String? errorText;
  final ValueChanged<String>? onChanged;

  const _InputField({
    required this.controller,
    required this.hintText,
    this.obscureText = false,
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
            color: AppColors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: errorText != null ? Colors.red : AppColors.primary,
              width: 1.2,
            ),
          ),
          child: TextField(
            controller: controller,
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

class _SocialButton extends StatelessWidget {
  final VoidCallback onTap;
  final Widget child;

  const _SocialButton({required this.onTap, required this.child});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 56,
        height: 56,
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Center(child: child),
      ),
    );
  }
}

enum _LoginMethod { email, phone }
