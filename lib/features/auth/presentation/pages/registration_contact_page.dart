import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl_phone_field/intl_phone_field.dart';
import 'package:opassage/core/router/app_router.dart';
import 'package:opassage/core/theme/app_theme.dart';
import 'package:opassage/core/utils/phone_number_utils.dart';
import 'package:opassage/features/auth/presentation/providers/auth_notifier.dart';
import 'package:opassage/features/auth/presentation/widgets/auth_hero_carousel.dart';
import 'package:opassage/features/auth/presentation/widgets/social_auth_button.dart';

class RegistrationContactPage extends ConsumerStatefulWidget {
  const RegistrationContactPage({super.key});

  @override
  ConsumerState<RegistrationContactPage> createState() =>
      _RegistrationContactPageState();
}

class _RegistrationContactPageState
    extends ConsumerState<RegistrationContactPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  String _countryCode = '+225';
  String _countryIsoCode = 'CI';
  String _completePhone = '';
  bool _loading = false;
  String? _error;

  bool get _hasEmail => _emailController.text.trim().isNotEmpty;
  bool get _hasPhone => _phoneController.text.trim().isNotEmpty;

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
    super.dispose();
  }

  void _contactChanged() {
    if (mounted) setState(() => _error = null);
  }

  Future<void> _submit() async {
    if (_loading || !(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      _rebuildPhone();
      final draft =
          await ref.read(authRepositoryProvider).startRegistrationVerification(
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
        setState(
            () => _error = error.toString().replaceFirst('Exception: ', ''));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _continueWithGoogle() async {
    if (_loading) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final idToken = await ref
          .read(googleAuthServiceProvider)
          .signInAndGetFirebaseIdToken();
      if (idToken == null || idToken.isEmpty) return;
      final draft = await ref
          .read(authRepositoryProvider)
          .verifyGoogleRegistration(firebaseIdToken: idToken);
      if (mounted) context.push(AppRoutes.registerRole, extra: draft);
    } catch (error) {
      if (mounted) {
        setState(
            () => _error = error.toString().replaceFirst('Exception: ', ''));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _continueWithFacebook() async {
    if (_loading) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await ref.read(authNotifierProvider.notifier).loginWithFacebook();
      final message = ref.read(authNotifierProvider).maybeWhen(
            failure: (value) => value,
            orElse: () => null,
          );
      if (mounted && message != null) setState(() => _error = message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final compact = media.size.height < 720 || media.size.width < 360;
    final imageHeight =
        (media.size.height * (compact ? .39 : .43)).clamp(250.0, 390.0);

    return Scaffold(
      resizeToAvoidBottomInset: false,
      backgroundColor: const Color(0xFFF9F7FF),
      body: Stack(
        children: [
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: imageHeight,
            child: const AuthHeroCarousel(),
          ),
          Positioned(
            top: media.padding.top + (compact ? 8 : 14),
            left: compact ? -20 : -8,
            child: AuthBrandLogo(compact: compact),
          ),
          Positioned(
            top: imageHeight - 30,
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
                  compact ? 22 : 30,
                  compact ? 18 : 24,
                  media.viewInsets.bottom + 28,
                ),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Bienvenue,',
                        style: TextStyle(
                          color: AppColors.primary,
                          fontSize: compact ? 25 : 31,
                          fontWeight: FontWeight.w900,
                          height: 1.05,
                        ),
                      ),
                      Text(
                        'Pour t’inscrire, renseigne ton contact',
                        style: TextStyle(
                          color: AppColors.primary,
                          fontSize: compact ? 20 : 25,
                          fontWeight: FontWeight.w800,
                          height: 1.08,
                        ),
                      ),
                      SizedBox(height: compact ? 18 : 26),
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
                              if (!_hasPhone) {
                                return 'Renseigne un numéro ou un email';
                              }
                              _rebuildPhone();
                              if (!PhoneNumberUtils.isValidInternational(
                                  _completePhone)) {
                                return 'Numéro international invalide';
                              }
                              if (_countryIsoCode == 'CI' &&
                                  !PhoneNumberUtils.isValidIvorianMobile(
                                      _completePhone)) {
                                return 'Saisis les 10 chiffres du numéro ivoirien';
                              }
                              return null;
                            },
                          ),
                        ),
                      ),
                      Center(
                        child: Padding(
                          padding: EdgeInsets.symmetric(
                            vertical: compact ? 2 : 6,
                          ),
                          child: const Text(
                            'ou',
                            style: TextStyle(
                              color: AppColors.primary,
                              fontSize: 18,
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
                              if (email.isEmpty) {
                                return 'Renseigne un email ou un numéro';
                              }
                              if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                                  .hasMatch(email)) {
                                return 'Adresse email invalide';
                              }
                              return null;
                            },
                          ),
                        ),
                      ),
                      if (_error != null) ...[
                        const SizedBox(height: 12),
                        Text(
                          _error!,
                          style: const TextStyle(
                            color: Color(0xFFE90B2F),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                      SizedBox(height: compact ? 18 : 24),
                      SizedBox(
                        width: double.infinity,
                        height: compact ? 50 : 56,
                        child: ElevatedButton(
                          onPressed: (_hasEmail || _hasPhone) && !_loading
                              ? _submit
                              : null,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: AppColors.accent,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          child: _loading
                              ? const SizedBox.square(
                                  dimension: 21,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.2,
                                    color: AppColors.accent,
                                  ),
                                )
                              : const Text(
                                  'Suivant',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                        ),
                      ),
                      SizedBox(height: compact ? 14 : 20),
                      const Center(
                        child: Text(
                          'Sinon',
                          style: TextStyle(
                            color: AppColors.primary,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      SizedBox(height: compact ? 10 : 14),
                      Center(
                        child: _loading
                            ? SizedBox.square(
                                dimension: compact ? 54 : 62,
                                child: const Center(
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
                                    size: compact ? 54 : 62,
                                    iconSize: compact ? 28 : 32,
                                    onPressed: _continueWithGoogle,
                                  ),
                                  const SizedBox(width: 16),
                                  SocialAuthButton(
                                    semanticLabel: 'Continuer avec Facebook',
                                    assetPath:
                                        'assets/images/facebook-logo.jpg',
                                    size: compact ? 54 : 62,
                                    iconSize: compact ? 28 : 32,
                                    onPressed: _continueWithFacebook,
                                  ),
                                ],
                              ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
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
        borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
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
