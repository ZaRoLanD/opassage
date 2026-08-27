import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:opassage/core/router/app_router.dart';
import 'package:opassage/features/security/biometric_dialog.dart';
import 'package:opassage/core/theme/app_theme.dart';
import 'package:opassage/features/auth/domain/models/registration_draft.dart';
import 'package:opassage/features/auth/presentation/providers/auth_notifier.dart';
import 'package:opassage/features/auth/presentation/providers/auth_state.dart';
import 'package:opassage/features/auth/presentation/widgets/auth_hero_carousel.dart';
import 'package:opassage/features/legal/presentation/pages/legal_page.dart';
import 'package:opassage/shared/models/user_role.dart';

class RegisterInfoPage extends ConsumerStatefulWidget {
  final RegistrationDetails details;

  const RegisterInfoPage({super.key, required this.details});

  @override
  ConsumerState<RegisterInfoPage> createState() => _RegisterInfoPageState();
}

class _RegisterInfoPageState extends ConsumerState<RegisterInfoPage> {
  final _formKey = GlobalKey<FormState>();
  final _pseudonymController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _referralCodeController = TextEditingController();
  bool _obscurePassword = true;
  bool _obscureConfirmation = true;
  bool _acceptedPolicy = false;
  bool _policyError = false;

  static const _policyLinkColor = Color(0xFFE90B2F);

  late final _termsRecognizer = TapGestureRecognizer()
    ..onTap = () => context.push(AppRoutes.legal, extra: LegalSection.terms);
  late final _privacyRecognizer = TapGestureRecognizer()
    ..onTap = () => context.push(AppRoutes.legal, extra: LegalSection.privacy);

  UserRole get _role => widget.details.role;
  RegistrationDraft get _draft => widget.details.draft;
  String get _roleValue => _role == UserRole.hote ? 'HOTE' : 'OPASSEUR';
  String get _roleLabel => _role == UserRole.hote ? 'Hôte' : 'O’Passeur';

  @override
  void dispose() {
    _pseudonymController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _referralCodeController.dispose();
    _termsRecognizer.dispose();
    _privacyRecognizer.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (!_acceptedPolicy) {
      setState(() => _policyError = true);
      return;
    }
    await ref.read(authNotifierProvider.notifier).register(
          pseudonym: _pseudonymController.text.trim(),
          email: _draft.usesEmail ? _draft.destination : null,
          phoneNumber: _draft.usesPhone ? _draft.destination : null,
          password: _passwordController.text,
          role: _roleValue,
          referralCode: _referralCodeController.text.trim(),
          verificationToken: _draft.verificationToken!,
        );
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authNotifierProvider);
    final loading =
        authState.maybeWhen(loading: () => true, orElse: () => false);

    ref.listen<AuthState>(authNotifierProvider, (_, next) {
      next.whenOrNull(
        authenticated: (user) async {
          await ref.read(pendingOtpServiceProvider).clear();
          if (!context.mounted) return;
          await BiometricSetupDialog.showIfNeeded(context, ref);
          if (context.mounted) context.go(homeRouteFor(user));
        },
      );
    });

    final media = MediaQuery.of(context);
    final compact = media.size.height < 720 || media.size.width < 360;
    final imageHeight =
        (media.size.height * (compact ? .34 : .40)).clamp(225.0, 350.0);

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
            top: media.padding.top + 8,
            left: compact ? 12 : 20,
            child: Row(
              children: [
                IconButton.outlined(
                  onPressed: () => context.pop(),
                  style: IconButton.styleFrom(
                    foregroundColor: AppColors.accent,
                    side: const BorderSide(color: AppColors.accent, width: 2),
                  ),
                  icon: const Icon(Icons.chevron_left_rounded),
                ),
                SizedBox(width: compact ? 2 : 8),
                AuthBrandLogo(compact: true),
              ],
            ),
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
                        'Création de compte',
                        style: TextStyle(
                          color: AppColors.primary,
                          fontSize: compact ? 25 : 31,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        'Profil : $_roleLabel • ${_draft.destination}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: AppColors.primary,
                          fontSize: compact ? 14 : 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      SizedBox(height: compact ? 18 : 26),
                      _InputField(
                        controller: _pseudonymController,
                        label: 'Pseudo ou prénom',
                        hintText: 'Entre 3 et 30 caractères',
                        textCapitalization: TextCapitalization.words,
                        validator: (value) {
                          final name = value?.trim() ?? '';
                          if (name.isEmpty) {
                            return 'Le pseudo ou prénom est obligatoire';
                          }
                          if (name.length < 3 || name.length > 30) {
                            return 'Utilise entre 3 et 30 caractères';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),
                      _InputField(
                        controller: _passwordController,
                        label: 'Code de sécurité',
                        hintText: '4 chiffres',
                        obscureText: _obscurePassword,
                        keyboardType: TextInputType.number,
                        maxLength: 4,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        suffixIcon: IconButton(
                          onPressed: () => setState(
                            () => _obscurePassword = !_obscurePassword,
                          ),
                          icon: Icon(
                            _obscurePassword
                                ? Icons.visibility_off
                                : Icons.visibility,
                          ),
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Le code de sécurité est obligatoire';
                          }
                          if (!RegExp(r'^\d{4}$').hasMatch(value)) {
                            return 'Le code doit contenir exactement 4 chiffres';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),
                      _InputField(
                        controller: _confirmPasswordController,
                        label: 'Confirmer le code de sécurité',
                        hintText: 'Saisis les mêmes 4 chiffres',
                        obscureText: _obscureConfirmation,
                        keyboardType: TextInputType.number,
                        maxLength: 4,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        suffixIcon: IconButton(
                          onPressed: () => setState(
                            () => _obscureConfirmation = !_obscureConfirmation,
                          ),
                          icon: Icon(
                            _obscureConfirmation
                                ? Icons.visibility_off
                                : Icons.visibility,
                          ),
                        ),
                        validator: (value) => value == _passwordController.text
                            ? null
                            : 'Les mots de passe ne correspondent pas',
                      ),
                      if (_role == UserRole.opasseur) ...[
                        const SizedBox(height: 14),
                        _InputField(
                          controller: _referralCodeController,
                          label: 'Code de parrainage (facultatif)',
                          textCapitalization: TextCapitalization.characters,
                        ),
                      ],
                      authState.maybeWhen(
                        failure: (message) => Padding(
                          padding: const EdgeInsets.only(top: 14),
                          child: Text(
                            message,
                            style: const TextStyle(
                              color: _policyLinkColor,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        orElse: () => const SizedBox.shrink(),
                      ),
                      SizedBox(height: compact ? 18 : 24),
                      _PolicyAgreement(
                        value: _acceptedPolicy,
                        showError: _policyError,
                        termsRecognizer: _termsRecognizer,
                        privacyRecognizer: _privacyRecognizer,
                        onChanged: (value) => setState(() {
                          _acceptedPolicy = value;
                          if (value) _policyError = false;
                        }),
                      ),
                      const SizedBox(height: 18),
                      SizedBox(
                        width: double.infinity,
                        height: compact ? 50 : 56,
                        child: ElevatedButton(
                          onPressed: loading ? null : _submit,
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
                              : const Text(
                                  'Créer mon compte',
                                  style: TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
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
}

class _PolicyAgreement extends StatelessWidget {
  final bool value;
  final bool showError;
  final TapGestureRecognizer termsRecognizer;
  final TapGestureRecognizer privacyRecognizer;
  final ValueChanged<bool> onChanged;

  const _PolicyAgreement({
    required this.value,
    required this.showError,
    required this.termsRecognizer,
    required this.privacyRecognizer,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Checkbox(
              value: value,
              activeColor: AppColors.primary,
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              onChanged: (checked) => onChanged(checked ?? false),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: RichText(
                text: TextSpan(
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 12.5,
                    height: 1.35,
                  ),
                  children: [
                    const TextSpan(text: 'J’accepte les '),
                    TextSpan(
                      text: 'Conditions générales d’utilisation',
                      style: const TextStyle(
                        color: _RegisterInfoPageState._policyLinkColor,
                        fontWeight: FontWeight.w800,
                      ),
                      recognizer: termsRecognizer,
                    ),
                    const TextSpan(text: ' et la '),
                    TextSpan(
                      text: 'Politique de confidentialité',
                      style: const TextStyle(
                        color: _RegisterInfoPageState._policyLinkColor,
                        fontWeight: FontWeight.w800,
                      ),
                      recognizer: privacyRecognizer,
                    ),
                    const TextSpan(text: '.'),
                  ],
                ),
              ),
            ),
          ],
        ),
        if (showError)
          const Padding(
            padding: EdgeInsets.only(left: 42, top: 4),
            child: Text(
              'Tu dois accepter les conditions pour continuer',
              style: TextStyle(
                color: _RegisterInfoPageState._policyLinkColor,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
      ],
    );
  }
}

class _InputField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String? hintText;
  final bool obscureText;
  final TextCapitalization textCapitalization;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final int? maxLength;
  final Widget? suffixIcon;
  final String? Function(String?)? validator;

  const _InputField({
    required this.controller,
    required this.label,
    this.hintText,
    this.obscureText = false,
    this.textCapitalization = TextCapitalization.none,
    this.keyboardType,
    this.inputFormatters,
    this.maxLength,
    this.suffixIcon,
    this.validator,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      obscureText: obscureText,
      textCapitalization: textCapitalization,
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
      maxLength: maxLength,
      validator: validator,
      style: const TextStyle(
        color: AppColors.primary,
        fontWeight: FontWeight.w700,
      ),
      decoration: InputDecoration(
        labelText: label,
        hintText: hintText,
        hintStyle: const TextStyle(fontSize: 13, color: AppColors.grey),
        counterText: '',
        suffixIcon: suffixIcon,
        filled: true,
        fillColor: Colors.white,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 18, vertical: 17),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.4),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.primary, width: 2),
        ),
      ),
    );
  }
}
