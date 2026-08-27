import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl_phone_field/intl_phone_field.dart';
import 'package:opassage/core/router/app_router.dart';
import 'package:opassage/core/theme/app_theme.dart';
import 'package:opassage/core/utils/phone_number_utils.dart';
import 'package:opassage/features/auth/presentation/providers/auth_notifier.dart';
import 'package:opassage/features/auth/presentation/providers/auth_state.dart';
import 'package:opassage/features/legal/presentation/pages/legal_page.dart';
import 'package:opassage/shared/models/user_role.dart';
import 'package:opassage/features/auth/presentation/widgets/auth_hero_carousel.dart';

class RegisterInfoPage extends ConsumerStatefulWidget {
  final UserRole role;

  const RegisterInfoPage({super.key, required this.role});

  @override
  ConsumerState<RegisterInfoPage> createState() => _RegisterInfoPageState();
}

class _RegisterInfoPageState extends ConsumerState<RegisterInfoPage> {
  final _formKey = GlobalKey<FormState>();
  final _pseudonymController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _referralCodeController = TextEditingController();
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool _acceptedPolicy = false;
  bool _policyError = false;
  String _completePhoneNumber = '';
  String _phoneCountryIsoCode = 'CI';
  String _phoneCountryCode = '+225';
  _ContactMethod _contactMethod = _ContactMethod.email;

  static const _policyLinkColor = Color(0xFFE90B2F);

  late final _termsRecognizer = TapGestureRecognizer()
    ..onTap = () => context.push(AppRoutes.legal, extra: LegalSection.terms);
  late final _privacyRecognizer = TapGestureRecognizer()
    ..onTap = () => context.push(AppRoutes.legal, extra: LegalSection.privacy);

  @override
  void dispose() {
    _pseudonymController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _referralCodeController.dispose();
    _termsRecognizer.dispose();
    _privacyRecognizer.dispose();
    super.dispose();
  }

  String get _roleValue => widget.role == UserRole.hote ? 'HOTE' : 'OPASSEUR';
  String get _roleLabel => widget.role == UserRole.hote ? 'Hôte' : "O’Passeur";

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (!_acceptedPolicy) {
      setState(() => _policyError = true);
      return;
    }
    setState(() => _policyError = false);
    await ref.read(authNotifierProvider.notifier).register(
          pseudonym: _pseudonymController.text.trim(),
          email: _contactMethod == _ContactMethod.email
              ? _emailController.text.trim()
              : null,
          phoneNumber: _contactMethod == _ContactMethod.phone
              ? _completePhoneNumber
              : null,
          password: _passwordController.text,
          role: _roleValue,
          referralCode: _referralCodeController.text.trim(),
        );
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authNotifierProvider);
    final isLoading =
        authState.maybeWhen(loading: () => true, orElse: () => false);

    ref.listen<AuthState>(authNotifierProvider, (_, next) {
      next.whenOrNull(
        authenticated: (user) => context.go(
            user.isVerified ? AppRoutes.home : AppRoutes.accountVerification),
      );
    });

    final mediaQuery = MediaQuery.of(context);
    final size = mediaQuery.size;
    final compactHeader = size.height < 720 || size.width < 360;
    final imageZoneHeight = size.height * (size.height < 720 ? 0.48 : 0.42);

    return Scaffold(
      backgroundColor: const Color(0xFFF9F7FF),
      // Évite que le Scaffold ne redimensionne tout le Stack (donc les
      // offsets calculés à partir de MediaQuery.size) à l'ouverture du
      // clavier — sans ça, la zone image/logo/texte, qui n'a pourtant
      // pas besoin de bouger, se relayoute inutilement sur chaque
      // frame de l'animation clavier, d'où la lenteur ressentie au
      // premier focus d'un champ. Le padding bas du formulaire gère
      // déjà l'espace du clavier via viewInsets.bottom.
      resizeToAvoidBottomInset: false,
      body: Stack(
        children: [
          // ── Zone image ────────────────────────────
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: imageZoneHeight,
            child: const AuthHeroCarousel(),
          ),

          // ── Dégradé (lisibilité logo/texte) ───────

          // ── Back ──────────────────────────────────
          Positioned(
            top: mediaQuery.padding.top + 12,
            left: 24,
            child: _BackButton(onTap: () => context.pop()),
          ),

          // ── Logo, juste sous la flèche de retour ──
          // left compensé : logo_violet.png a une marge transparente
          // intégrée à gauche du dessin, un left identique au texte
          // ferait paraître le logo décalé à droite.
          Positioned(
            top: mediaQuery.padding.top + (compactHeader ? 76 : 92),
            left: -8,
            child: AuthBrandLogo(compact: compactHeader),
          ),

          // ── Texte d'accroche sur l'image ─────────

          // ── Panneau formulaire arrondi ────────────
          Positioned(
            top: imageZoneHeight - 32,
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
                padding: EdgeInsets.fromLTRB(
                  24,
                  28,
                  24,
                  MediaQuery.of(context).viewInsets.bottom + 28,
                ),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Création de compte',
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontSize: 32,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Statut sélectionné : $_roleLabel',
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 30),
                      _InputField(
                        controller: _pseudonymController,
                        label: 'Pseudo',
                        hintText: 'Entre 3 et 30 caractères',
                        validator: (value) {
                          final pseudonym = value?.trim() ?? '';
                          if (pseudonym.isEmpty) {
                            return 'Le pseudo est obligatoire';
                          }
                          if (pseudonym.length < 3 || pseudonym.length > 30) {
                            return 'Le pseudo doit contenir entre 3 et 30 caractères';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Comment souhaites-tu vérifier ton compte ?',
                        style: TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 10),
                      SegmentedButton<_ContactMethod>(
                        segments: const [
                          ButtonSegment(
                            value: _ContactMethod.email,
                            icon: Icon(Icons.email_outlined),
                            label: Text('Email'),
                          ),
                          ButtonSegment(
                            value: _ContactMethod.phone,
                            icon: Icon(Icons.sms_outlined),
                            label: Text('Téléphone'),
                          ),
                        ],
                        selected: {_contactMethod},
                        showSelectedIcon: false,
                        onSelectionChanged: (selection) => setState(() {
                          _contactMethod = selection.first;
                          _formKey.currentState?.reset();
                        }),
                        style: ButtonStyle(
                          foregroundColor: WidgetStateProperty.resolveWith(
                            (states) => states.contains(WidgetState.selected)
                                ? AppColors.accent
                                : AppColors.primary,
                          ),
                          backgroundColor: WidgetStateProperty.resolveWith(
                            (states) => states.contains(WidgetState.selected)
                                ? AppColors.primary
                                : Colors.white,
                          ),
                          side: const WidgetStatePropertyAll(
                            BorderSide(color: AppColors.primary),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      if (_contactMethod == _ContactMethod.email)
                        _InputField(
                          controller: _emailController,
                          label: 'Email',
                          keyboardType: TextInputType.emailAddress,
                          validator: _emailValidator,
                        )
                      else
                        IntlPhoneField(
                          controller: _phoneController,
                          initialCountryCode: 'CI',
                          languageCode: 'fr',
                          disableLengthCheck: true,
                          keyboardType: TextInputType.phone,
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w700,
                          ),
                          dropdownTextStyle: const TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w700,
                          ),
                          decoration: _inputDecoration('Téléphone'),
                          onChanged: (phone) {
                            _phoneCountryIsoCode = phone.countryISOCode;
                            _phoneCountryCode = phone.countryCode;
                            _rebuildPhoneNumber();
                          },
                          onCountryChanged: (country) {
                            _phoneCountryIsoCode = country.code;
                            _phoneCountryCode = '+${country.fullCountryCode}';
                            _rebuildPhoneNumber();
                          },
                          validator: (_) => _phoneValidator(),
                        ),
                      const SizedBox(height: 16),
                      _InputField(
                        controller: _passwordController,
                        label: 'Mot de passe',
                        hintText: 'Au moins 8 caractères',
                        obscureText: _obscurePassword,
                        suffixIcon: IconButton(
                          onPressed: () => setState(
                              () => _obscurePassword = !_obscurePassword),
                          icon: Icon(_obscurePassword
                              ? Icons.visibility_off
                              : Icons.visibility),
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Le mot de passe est obligatoire';
                          }
                          if (value.length < 8) {
                            return 'Minimum 8 caractères';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      _InputField(
                        controller: _confirmPasswordController,
                        label: 'Confirmer le mot de passe',
                        hintText: 'Au moins 8 caractères',
                        obscureText: _obscureConfirmPassword,
                        suffixIcon: IconButton(
                          onPressed: () => setState(() =>
                              _obscureConfirmPassword =
                                  !_obscureConfirmPassword),
                          icon: Icon(_obscureConfirmPassword
                              ? Icons.visibility_off
                              : Icons.visibility),
                        ),
                        validator: (value) => value == _passwordController.text
                            ? null
                            : 'Les mots de passe ne correspondent pas',
                      ),
                      if (widget.role == UserRole.opasseur) ...[
                        const SizedBox(height: 16),
                        _InputField(
                          controller: _referralCodeController,
                          label: 'Code de parrainage (facultatif)',
                          textCapitalization: TextCapitalization.characters,
                        ),
                      ],
                      authState.maybeWhen(
                        failure: (message) => Padding(
                          padding: const EdgeInsets.only(top: 18),
                          child: Text(
                            message,
                            style: const TextStyle(
                              color: Color(0xFFE90B2F),
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        orElse: () => const SizedBox.shrink(),
                      ),
                      const SizedBox(height: 28),
                      SizedBox(
                        width: double.infinity,
                        height: 56,
                        child: ElevatedButton(
                          onPressed: isLoading ? null : _submit,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: AppColors.accent,
                            disabledBackgroundColor:
                                AppColors.primary.withValues(alpha: 0.55),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16)),
                            elevation: 0,
                          ),
                          child: isLoading
                              ? const SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.4,
                                    color: AppColors.accent,
                                  ),
                                )
                              : const Text(
                                  'Créer mon compte',
                                  style: TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w900),
                                ),
                        ),
                      ),
                      const SizedBox(height: 18),

                      // ── Politique de confidentialité ──
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(
                            width: 24,
                            height: 24,
                            child: Checkbox(
                              value: _acceptedPolicy,
                              activeColor: AppColors.primary,
                              materialTapTargetSize:
                                  MaterialTapTargetSize.shrinkWrap,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(4),
                              ),
                              onChanged: (value) => setState(() {
                                _acceptedPolicy = value ?? false;
                                if (_acceptedPolicy) _policyError = false;
                              }),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: RichText(
                              text: TextSpan(
                                style: const TextStyle(
                                  color: AppColors.textPrimary,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                  height: 1.35,
                                ),
                                children: [
                                  const TextSpan(text: "J'accepte les "),
                                  TextSpan(
                                    text: "Conditions générale d'utilisation",
                                    style: const TextStyle(
                                      color: _policyLinkColor,
                                      fontWeight: FontWeight.w800,
                                    ),
                                    recognizer: _termsRecognizer,
                                  ),
                                  const TextSpan(text: ' et la '),
                                  TextSpan(
                                    text: 'Politique de Confidentialité',
                                    style: const TextStyle(
                                      color: _policyLinkColor,
                                      fontWeight: FontWeight.w800,
                                    ),
                                    recognizer: _privacyRecognizer,
                                  ),
                                  const TextSpan(text: '.'),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (_policyError)
                        const Padding(
                          padding: EdgeInsets.only(top: 4, left: 34),
                          child: Text(
                            "Tu dois accepter les conditions pour continuer",
                            style: TextStyle(
                              color: _policyLinkColor,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      const SizedBox(height: 10),
                      const Text(
                        "NB : La création d'un compte suppose que tu as "
                        "consulté et accepté les Conditions Générales "
                        "d'Utilisation et la politique de confidentialité.",
                        style: TextStyle(
                          color: _policyLinkColor,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          height: 1.35,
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

  String? _emailValidator(String? value) {
    final email = value?.trim() ?? '';
    if (email.isEmpty) return 'L’email est obligatoire';
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      return 'Email invalide';
    }
    return null;
  }

  String? _phoneValidator() {
    _rebuildPhoneNumber();
    if (_phoneController.text.trim().isEmpty || _completePhoneNumber.isEmpty) {
      return 'Le téléphone est obligatoire';
    }
    if (!PhoneNumberUtils.isValidInternational(_completePhoneNumber)) {
      return 'Numéro international invalide';
    }
    if (_phoneCountryIsoCode == 'CI' &&
        !PhoneNumberUtils.isValidIvorianMobile(_completePhoneNumber)) {
      return 'Saisis les 10 chiffres du numéro ivoirien';
    }
    return null;
  }

  void _rebuildPhoneNumber() {
    _completePhoneNumber = PhoneNumberUtils.normalize(
      countryCode: _phoneCountryCode,
      // Le controller conserve les chiffres tels que l'utilisateur les voit,
      // notamment le zéro initial des numéros ivoiriens.
      nationalNumber: _phoneController.text,
    );
  }

  InputDecoration _inputDecoration(String label) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(
        color: AppColors.primary,
        fontWeight: FontWeight.w700,
      ),
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppColors.primary, width: 1.4),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppColors.primary, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: Color(0xFFE90B2F), width: 1.5),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: Color(0xFFE90B2F), width: 2),
      ),
    );
  }
}

enum _ContactMethod { email, phone }

class _BackButton extends StatelessWidget {
  final VoidCallback onTap;

  const _BackButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        width: 56,
        height: 56,
        decoration: BoxDecoration(
          border: Border.all(color: AppColors.accent, width: 2),
          borderRadius: BorderRadius.circular(14),
        ),
        child: const Icon(Icons.chevron_left_rounded,
            color: AppColors.accent, size: 34),
      ),
    );
  }
}

class _InputField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String? hintText;
  final bool obscureText;
  final TextInputType? keyboardType;
  final TextCapitalization textCapitalization;
  final Widget? suffixIcon;
  final String? Function(String?)? validator;

  const _InputField({
    required this.controller,
    required this.label,
    this.hintText,
    this.obscureText = false,
    this.keyboardType,
    this.textCapitalization = TextCapitalization.none,
    this.suffixIcon,
    this.validator,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      obscureText: obscureText,
      keyboardType: keyboardType,
      textCapitalization: textCapitalization,
      validator: validator,
      style: const TextStyle(
          color: AppColors.primary, fontWeight: FontWeight.w700),
      decoration: InputDecoration(
        labelText: label,
        hintText: hintText,
        hintStyle: const TextStyle(
          color: AppColors.grey,
          fontSize: 13,
          fontWeight: FontWeight.w400,
        ),
        labelStyle: const TextStyle(
            color: AppColors.primary, fontWeight: FontWeight.w700),
        suffixIcon: suffixIcon,
        filled: true,
        fillColor: Colors.white,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.4),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.primary, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Color(0xFFE90B2F), width: 1.5),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Color(0xFFE90B2F), width: 2),
        ),
      ),
    );
  }
}
