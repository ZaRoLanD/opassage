import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl_phone_field/intl_phone_field.dart';
import 'package:opassage/core/router/app_router.dart';
import 'package:opassage/features/security/biometric_dialog.dart';
import 'package:opassage/core/theme/app_theme.dart';
import 'package:opassage/core/utils/phone_number_utils.dart';
import 'package:opassage/core/utils/toast_service.dart';
import 'package:opassage/features/auth/domain/models/registration_draft.dart';
import 'package:opassage/features/auth/presentation/providers/auth_notifier.dart';
import 'package:opassage/features/auth/presentation/providers/auth_state.dart';
import 'package:opassage/features/auth/presentation/widgets/auth_hero_carousel.dart';
import 'package:opassage/features/auth/presentation/widgets/social_auth_button.dart';

class LoginPage extends ConsumerStatefulWidget {
  final RegistrationDraft? verifiedContact;

  const LoginPage({super.key, this.verifiedContact});

  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  String _countryCode = '+225';
  String _countryIsoCode = 'CI';
  String _completePhone = '';
  bool _loadingContact = false;
  bool _obscurePassword = true;
  bool _legacyPasswordMode = false;
  String? _contactError;

  bool get _hasEmail => _emailController.text.trim().isNotEmpty;
  bool get _hasPhone => _phoneController.text.trim().isNotEmpty;
  bool get _passwordStage => widget.verifiedContact?.isVerified == true;

  @override
  void initState() {
    super.initState();
    _emailController.addListener(_contactChanged);
    _phoneController.addListener(_contactChanged);
  }

  @override
  void dispose() {
    _emailController
      ..removeListener(_contactChanged)
      ..dispose();
    _phoneController
      ..removeListener(_contactChanged)
      ..dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _contactChanged() {
    if (mounted) setState(() => _contactError = null);
  }

  Future<void> _requestOtp() async {
    if (_loadingContact || !(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    setState(() {
      _loadingContact = true;
      _contactError = null;
    });
    try {
      _rebuildPhone();
      final draft =
          await ref.read(authRepositoryProvider).startLoginVerification(
                email: _hasEmail ? _emailController.text.trim() : null,
                phoneNumber: _hasPhone ? _completePhone : null,
              );
      final resumable =
          await ref.read(pendingOtpServiceProvider).rememberChallenge(draft);
      if (mounted) {
        context.push(AppRoutes.accountVerification, extra: resumable);
      }
    } catch (error) {
      if (mounted) {
        setState(() =>
            _contactError = error.toString().replaceFirst('Exception: ', ''));
      }
    } finally {
      if (mounted) setState(() => _loadingContact = false);
    }
  }

  Future<void> _login() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final draft = widget.verifiedContact!;
    await ref.read(authNotifierProvider.notifier).login(
          identifier: draft.destination,
          password: _passwordController.text,
          verificationToken: draft.verificationToken!,
        );
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authNotifierProvider);
    final media = MediaQuery.of(context);
    final compact = media.size.height < 720 || media.size.width < 360;
    final heroHeight =
        (media.size.height * (compact ? .37 : .42)).clamp(240.0, 370.0);

    ref.listen<AuthState>(authNotifierProvider, (_, next) {
      if (!(ModalRoute.of(context)?.isCurrent ?? true)) return;
      next.whenOrNull(
        authenticated: (user) async {
          await ref.read(pendingOtpServiceProvider).clear();
          if (!context.mounted) return;
          ToastService.success(context, 'Connexion réussie');
          await BiometricSetupDialog.showIfNeeded(context, ref);
          if (!context.mounted) return;
          context.go(homeRouteFor(user));
        },
      );
    });

    return Scaffold(
      resizeToAvoidBottomInset: false,
      backgroundColor: const Color(0xFFF9F7FF),
      body: Stack(
        children: [
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: heroHeight,
            child: const AuthHeroCarousel(),
          ),
          Positioned(
            top: media.padding.top + (compact ? 8 : 14),
            left: compact ? -20 : -8,
            child: AuthBrandLogo(compact: compact),
          ),
          Positioned(
            top: heroHeight - 30,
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
                  compact ? 22 : 28,
                  compact ? 18 : 24,
                  media.viewInsets.bottom + 24,
                ),
                child: Form(
                  key: _formKey,
                  child: _passwordStage
                      ? _passwordForm(authState, compact)
                      : _contactForm(authState, compact),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _contactForm(AuthState authState, bool compact) {
    final socialLoading =
        authState.maybeWhen(loading: () => true, orElse: () => false);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Bienvenue,',
          style: TextStyle(
            color: AppColors.primary,
            fontSize: compact ? 24 : 30,
            fontWeight: FontWeight.w900,
            height: 1.05,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Si c’est ta première fois ici, crée ton compte.',
          style: TextStyle(
            color: AppColors.textSecondary,
            fontSize: compact ? 14 : 15,
            fontWeight: FontWeight.w600,
            height: 1.35,
          ),
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            onPressed: () => context.push(AppRoutes.register),
            style: TextButton.styleFrom(
              foregroundColor: AppColors.primary,
              padding: const EdgeInsets.symmetric(vertical: 4),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(
              'S’inscrire',
              style: TextStyle(
                fontSize: compact ? 15 : 16,
                fontWeight: FontWeight.w900,
                decoration: TextDecoration.underline,
                decorationThickness: 1.5,
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Si tu as déjà un compte, renseigne ton numéro WhatsApp ou ton adresse email.',
          style: TextStyle(
            color: AppColors.primary,
            fontSize: compact ? 14 : 15,
            fontWeight: FontWeight.w600,
            height: 1.35,
          ),
        ),
        SizedBox(height: compact ? 14 : 18),
        AnimatedOpacity(
          opacity: _hasEmail ? .42 : 1,
          duration: const Duration(milliseconds: 180),
          child: IgnorePointer(
            ignoring: _hasEmail,
            child: IntlPhoneField(
              controller: _phoneController,
              initialCountryCode: 'CI',
              languageCode: 'fr',
              disableLengthCheck: true,
              enabled: !_hasEmail,
              keyboardType: TextInputType.phone,
              decoration: _decoration('Numéro WhatsApp*'),
              onChanged: (phone) {
                _countryCode = phone.countryCode;
                _countryIsoCode = phone.countryISOCode;
                _rebuildPhone();
              },
              onCountryChanged: (country) {
                _countryCode = '+${country.fullCountryCode}';
                _countryIsoCode = country.code;
                _rebuildPhone();
              },
              validator: (_) {
                if (_hasEmail) return null;
                if (!_hasPhone) return 'Renseigne un numéro ou un email';
                _rebuildPhone();
                if (!PhoneNumberUtils.isValidInternational(_completePhone)) {
                  return 'Numéro international invalide';
                }
                if (_countryIsoCode == 'CI' &&
                    !PhoneNumberUtils.isValidIvorianMobile(_completePhone)) {
                  return 'Saisis les 10 chiffres du numéro ivoirien';
                }
                return null;
              },
            ),
          ),
        ),
        const Center(
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: 4),
            child: Text(
              'ou',
              style: TextStyle(
                color: AppColors.primary,
                fontSize: 17,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
        AnimatedOpacity(
          opacity: _hasPhone ? .42 : 1,
          duration: const Duration(milliseconds: 180),
          child: IgnorePointer(
            ignoring: _hasPhone,
            child: TextFormField(
              controller: _emailController,
              enabled: !_hasPhone,
              keyboardType: TextInputType.emailAddress,
              decoration: _decoration('Adresse email*'),
              validator: (value) {
                if (_hasPhone) return null;
                final email = value?.trim() ?? '';
                if (email.isEmpty) return 'Renseigne un email ou un numéro';
                if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
                  return 'Adresse email invalide';
                }
                return null;
              },
            ),
          ),
        ),
        if (_contactError != null) ...[
          const SizedBox(height: 10),
          Text(
            _contactError!,
            style: const TextStyle(
              color: Color(0xFFE90B2F),
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
        SizedBox(height: compact ? 16 : 22),
        _PrimaryButton(
          loading: _loadingContact,
          label: 'Suivant',
          onPressed: (_hasEmail || _hasPhone) ? _requestOtp : null,
        ),
        SizedBox(height: compact ? 12 : 18),
        const Center(
          child: Text(
            'Sinon',
            style: TextStyle(color: AppColors.primary),
          ),
        ),
        const SizedBox(height: 8),
        Center(
          child: socialLoading
              ? const SizedBox.square(
                  dimension: 56,
                  child: Center(
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.primary,
                    ),
                  ),
                )
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SocialAuthButton(
                      semanticLabel: 'Continuer avec Google',
                      assetPath: 'assets/images/google-logo.png',
                      onPressed: _loadingContact
                          ? null
                          : () => ref
                              .read(authNotifierProvider.notifier)
                              .loginWithGoogle(),
                    ),
                    const SizedBox(width: 16),
                    SocialAuthButton(
                      semanticLabel: 'Continuer avec Facebook',
                      assetPath: 'assets/images/facebook-logo.jpg',
                      onPressed: _loadingContact
                          ? null
                          : () => ref
                              .read(authNotifierProvider.notifier)
                              .loginWithFacebook(),
                    ),
                  ],
                ),
        ),
        authState.maybeWhen(
          failure: (message) => Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Color(0xFFE90B2F),
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          orElse: () => const SizedBox.shrink(),
        ),
      ],
    );
  }

  Widget _passwordForm(AuthState authState, bool compact) {
    final loading =
        authState.maybeWhen(loading: () => true, orElse: () => false);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Entre ton code de sécurité',
          style: TextStyle(
            color: AppColors.primary,
            fontSize: compact ? 25 : 31,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          widget.verifiedContact!.destination,
          style: const TextStyle(
            color: AppColors.primary,
            fontWeight: FontWeight.w700,
          ),
        ),
        SizedBox(height: compact ? 18 : 26),
        TextFormField(
          key: ValueKey('password-input-$_legacyPasswordMode'),
          controller: _passwordController,
          autofocus: true,
          obscureText: _obscurePassword,
          keyboardType: _legacyPasswordMode
              ? TextInputType.visiblePassword
              : TextInputType.number,
          enableSuggestions: false,
          autocorrect: false,
          maxLength: _legacyPasswordMode ? null : 4,
          inputFormatters: _legacyPasswordMode
              ? null
              : [FilteringTextInputFormatter.digitsOnly],
          textInputAction: TextInputAction.done,
          onFieldSubmitted: (_) => _login(),
          decoration: _decoration(_legacyPasswordMode
                  ? 'Ancien mot de passe (lettres et chiffres acceptés)'
                  : 'Code de sécurité • 4 chiffres')
              .copyWith(
            counterText: '',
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
          ),
          validator: (value) {
            if (value == null || value.isEmpty) {
              return _legacyPasswordMode
                  ? 'L’ancien mot de passe est obligatoire'
                  : 'Le code de sécurité est obligatoire';
            }
            if (!_legacyPasswordMode && !RegExp(r'^\d{4}$').hasMatch(value)) {
              return 'Le code doit contenir exactement 4 chiffres';
            }
            if (_legacyPasswordMode && value.length < 6) {
              return 'Saisis ton ancien mot de passe';
            }
            return null;
          },
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            onPressed: () {
              _passwordController.clear();
              setState(() => _legacyPasswordMode = !_legacyPasswordMode);
            },
            child: Text(
              _legacyPasswordMode
                  ? 'Utiliser mon code de sécurité à 4 chiffres'
                  : 'J’utilise encore mon ancien mot de passe',
            ),
          ),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: () => context.push(AppRoutes.forgotPassword),
            child: const Text('Code oublié ?'),
          ),
        ),
        authState.maybeWhen(
          failure: (message) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              message,
              style: const TextStyle(
                color: Color(0xFFE90B2F),
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          orElse: () => const SizedBox.shrink(),
        ),
        _PrimaryButton(
          loading: loading,
          label: 'Se connecter',
          onPressed: _login,
        ),
        const SizedBox(height: 10),
        Center(
          child: TextButton(
            onPressed: () => context.go(AppRoutes.login),
            child: const Text('Utiliser un autre contact'),
          ),
        ),
      ],
    );
  }

  void _rebuildPhone() {
    _completePhone = PhoneNumberUtils.normalize(
      countryCode: _countryCode,
      nationalNumber: _phoneController.text,
    );
  }

  InputDecoration _decoration(String label) {
    return InputDecoration(
      labelText: label,
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 17),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppColors.primary, width: 1.4),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppColors.primary, width: 2),
      ),
      disabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(
          color: AppColors.primary.withValues(alpha: .35),
        ),
      ),
    );
  }
}

class _PrimaryButton extends StatelessWidget {
  final bool loading;
  final String label;
  final VoidCallback? onPressed;

  const _PrimaryButton({
    required this.loading,
    required this.label,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: ElevatedButton(
        onPressed: loading ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.accent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        child: loading
            ? const SizedBox.square(
                dimension: 21,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppColors.accent,
                ),
              )
            : Text(
                label,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w900,
                ),
              ),
      ),
    );
  }
}
