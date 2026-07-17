import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl_phone_field/intl_phone_field.dart';
import 'package:opassage/core/router/app_router.dart';
import 'package:opassage/core/theme/app_theme.dart';
import 'package:opassage/features/auth/presentation/providers/auth_notifier.dart';
import 'package:opassage/features/auth/presentation/providers/auth_state.dart';
import 'package:opassage/features/legal/presentation/pages/legal_page.dart';
import 'package:opassage/shared/models/user_role.dart';

class RegisterInfoPage extends ConsumerStatefulWidget {
  final UserRole role;

  const RegisterInfoPage({super.key, required this.role});

  @override
  ConsumerState<RegisterInfoPage> createState() => _RegisterInfoPageState();
}

class _RegisterInfoPageState extends ConsumerState<RegisterInfoPage> {
  final _formKey = GlobalKey<FormState>();
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool _acceptedPolicy = false;
  bool _policyError = false;
  String _completePhoneNumber = '';

  static const _policyLinkColor = Color(0xFFE90B2F);

  late final _termsRecognizer = TapGestureRecognizer()
    ..onTap = () => context.push(AppRoutes.legal, extra: LegalSection.terms);
  late final _privacyRecognizer = TapGestureRecognizer()
    ..onTap = () => context.push(AppRoutes.legal, extra: LegalSection.privacy);

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _termsRecognizer.dispose();
    _privacyRecognizer.dispose();
    super.dispose();
  }

  String get _roleValue => widget.role == UserRole.hote ? 'HOTE' : 'OPASSEUR';
  String get _roleLabel => widget.role == UserRole.hote ? 'Hôte' : "O’Passeur";

  String get _tagline => widget.role == UserRole.hote
      ? "Rejoins l'aventure O’Passage et fais découvrir ton "
          "hébergement à de nouveaux voyageurs."
      : "Plonge dans l'univers des belles expériences dans ton "
          "hébergement avec O’Passage, ton appli.";

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (!_acceptedPolicy) {
      setState(() => _policyError = true);
      return;
    }
    setState(() => _policyError = false);
    await ref.read(authNotifierProvider.notifier).register(
          firstName: _firstNameController.text.trim(),
          lastName: _lastNameController.text.trim(),
          email: _emailController.text.trim(),
          phoneNumber: _completePhoneNumber,
          password: _passwordController.text,
          role: _roleValue,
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

    final size = MediaQuery.of(context).size;
    const imageZoneHeight = 0.42;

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
            height: size.height * imageZoneHeight,
            child: Image.asset(
              'assets/images/register.jpg',
              fit: BoxFit.cover,
            ),
          ),

          // ── Dégradé (lisibilité logo/texte) ───────
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: size.height * imageZoneHeight,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: const [0.0, 0.5, 1.0],
                  colors: [
                    Colors.black.withValues(alpha: 0.35),
                    Colors.black.withValues(alpha: 0.05),
                    Colors.black.withValues(alpha: 0.4),
                  ],
                ),
              ),
            ),
          ),

          // ── Back ──────────────────────────────────
          Positioned(
            top: MediaQuery.of(context).padding.top + 12,
            left: 24,
            child: _BackButton(onTap: () => context.pop()),
          ),

          // ── Logo, juste sous la flèche de retour ──
          // left compensé : logo_violet.png a une marge transparente
          // intégrée à gauche du dessin, un left identique au texte
          // ferait paraître le logo décalé à droite.
          Positioned(
            top: MediaQuery.of(context).padding.top + 12 + 56 + 56,
            left: -8,
            child: Image.asset(
              'assets/images/logo_violet.png',
              width: 270,
              fit: BoxFit.contain,
            ),
          ),

          // ── Texte d'accroche sur l'image ─────────
          Positioned(
            top: size.height * imageZoneHeight - 160,
            left: 24,
            right: 24,
            child: Text(
              _tagline,
              style: const TextStyle(
                color: AppColors.accent,
                fontSize: 22,
                fontWeight: FontWeight.w800,
                height: 1.25,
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

          // ── Panneau formulaire arrondi ────────────
          Positioned(
            top: size.height * imageZoneHeight - 32,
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
                        controller: _firstNameController,
                        label: 'Prénom',
                        validator: (value) =>
                            _required(value, 'Le prénom est obligatoire'),
                      ),
                      const SizedBox(height: 16),
                      _InputField(
                        controller: _lastNameController,
                        label: 'Nom',
                        validator: (value) =>
                            _required(value, 'Le nom est obligatoire'),
                      ),
                      const SizedBox(height: 16),
                      _InputField(
                        controller: _emailController,
                        label: 'Email',
                        keyboardType: TextInputType.emailAddress,
                        validator: _emailValidator,
                      ),
                      const SizedBox(height: 16),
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
                          _completePhoneNumber = phone.number.trim().isEmpty
                              ? ''
                              : phone.completeNumber;
                        },
                        validator: (_) => _phoneValidator(),
                      ),
                      const SizedBox(height: 16),
                      _InputField(
                        controller: _passwordController,
                        label: 'Mot de passe',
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

  String? _required(String? value, String message) {
    return value == null || value.trim().isEmpty ? message : null;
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
    if (_phoneController.text.trim().isEmpty || _completePhoneNumber.isEmpty) {
      return 'Le téléphone est obligatoire';
    }
    if (!RegExp(r'^\+[1-9]\d{7,14}$').hasMatch(_completePhoneNumber)) {
      return 'Numéro international invalide';
    }
    return null;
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
  final bool obscureText;
  final TextInputType? keyboardType;
  final Widget? suffixIcon;
  final String? Function(String?)? validator;

  const _InputField({
    required this.controller,
    required this.label,
    this.obscureText = false,
    this.keyboardType,
    this.suffixIcon,
    this.validator,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      obscureText: obscureText,
      keyboardType: keyboardType,
      validator: validator,
      style: const TextStyle(
          color: AppColors.primary, fontWeight: FontWeight.w700),
      decoration: InputDecoration(
        labelText: label,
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
