import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl_phone_field/intl_phone_field.dart';
import 'package:intl_phone_field/countries.dart';
import 'package:opassage/core/api/dio_provider.dart';
import 'package:opassage/core/router/app_router.dart';
import 'package:opassage/core/theme/app_theme.dart';
import 'package:opassage/features/auth/presentation/providers/auth_notifier.dart';
import 'package:opassage/features/auth/presentation/providers/auth_state.dart';
import 'package:opassage/features/auth/domain/models/registration_draft.dart';
import 'package:opassage/shared/models/user.dart';
import 'package:opassage/features/auth/presentation/widgets/auth_hero_carousel.dart';

class AccountVerificationPage extends ConsumerStatefulWidget {
  final RegistrationDraft? registrationDraft;

  const AccountVerificationPage({super.key, this.registrationDraft});

  @override
  ConsumerState<AccountVerificationPage> createState() =>
      _AccountVerificationPageState();
}

class _AccountVerificationPageState
    extends ConsumerState<AccountVerificationPage> with WidgetsBindingObserver {
  static const _maxOtpRequestsPerHour = 5;
  static const _otpCooldownSeconds = 60;
  static const _automaticRefreshThrottle = Duration(seconds: 2);

  final _otpController = TextEditingController();
  String? _phoneMessage;
  String? _emailMessage;
  bool _phoneCodeSent = false;
  bool _phoneSending = false;
  bool _phoneVerifying = false;
  bool _emailSending = false;
  bool _contactsSaving = false;
  bool _statusRefreshing = false;
  bool _isLeaving = false;
  int _otpRequestsThisSession = 0;
  int _otpCooldownRemaining = 0;
  Timer? _otpCooldownTimer;
  DateTime? _lastAutomaticRefreshAt;

  Future<void> _editContacts(User user) async {
    final result = await showModalBottomSheet<({String email, String phone})>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      builder: (_) => _EditContactsSheet(user: user),
    );
    if (result == null || !mounted) return;

    setState(() => _contactsSaving = true);
    final error = await ref
        .read(authNotifierProvider.notifier)
        .updateVerificationContacts(
          email: result.email,
          phoneNumber: result.phone,
        );
    if (!mounted) return;
    setState(() => _contactsSaving = false);
    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error)),
      );
      return;
    }

    setState(() {
      _phoneCodeSent = false;
      _phoneMessage = null;
      _emailMessage = null;
      _otpController.clear();
    });
  }

  Future<void> _leaveVerification() async {
    if (_isLeaving) return;
    setState(() => _isLeaving = true);
    try {
      await ref.read(authNotifierProvider.notifier).logout();
      if (mounted) context.go(AppRoutes.login);
    } finally {
      if (mounted) setState(() => _isLeaving = false);
    }
  }

  Future<void> _sendVerificationEmail(String? email) async {
    if (email == null || email.trim().isEmpty) {
      setState(() => _emailMessage = 'Aucun email renseigné');
      return;
    }

    setState(() {
      _emailSending = true;
      _emailMessage = null;
    });
    try {
      await ref.read(authNotifierProvider.notifier).sendVerificationEmail();
      if (!mounted) return;

      final error = ref.read(authNotifierProvider).whenOrNull(
            failure: (message) => message,
          );
      setState(() {
        _emailMessage = error ??
            'Email envoyé. Vérifie ta boîte de réception et tes spams, ouvre le lien, puis reviens dans O’Passage.';
      });
    } finally {
      if (mounted) setState(() => _emailSending = false);
    }
  }

  Future<void> _refreshStatus() async {
    if (_statusRefreshing) return;
    setState(() => _statusRefreshing = true);
    try {
      await ref.read(authNotifierProvider.notifier).refreshVerificationStatus();
    } finally {
      if (mounted) setState(() => _statusRefreshing = false);
    }
  }

  void _refreshStatusAutomatically() {
    final now = DateTime.now();
    final previousRefresh = _lastAutomaticRefreshAt;
    if (previousRefresh != null &&
        now.difference(previousRefresh) < _automaticRefreshThrottle) {
      return;
    }
    _lastAutomaticRefreshAt = now;
    unawaited(_refreshStatus());
  }

  @override
  void initState() {
    super.initState();
    if (widget.registrationDraft != null) return;
    WidgetsBinding.instance.addObserver(this);
    Future.microtask(_refreshStatusAutomatically);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (widget.registrationDraft != null) return;
    if (state == AppLifecycleState.resumed) {
      _refreshStatusAutomatically();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _otpCooldownTimer?.cancel();
    _otpController.dispose();
    super.dispose();
  }

  bool get _canRequestOtp =>
      !_phoneSending &&
      _otpCooldownRemaining == 0 &&
      _otpRequestsThisSession < _maxOtpRequestsPerHour;

  String get _otpActionLabel {
    if (_otpRequestsThisSession >= _maxOtpRequestsPerHour) {
      return 'Limite atteinte';
    }
    if (_otpCooldownRemaining > 0) {
      return 'Renvoyer dans ${_otpCooldownRemaining}s';
    }
    return _phoneCodeSent
        ? 'Renvoyer le code WhatsApp'
        : 'Recevoir le code WhatsApp';
  }

  void _startOtpCooldown() {
    _otpCooldownTimer?.cancel();
    setState(() => _otpCooldownRemaining = _otpCooldownSeconds);
    _otpCooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_otpCooldownRemaining <= 1) {
        timer.cancel();
        setState(() => _otpCooldownRemaining = 0);
      } else {
        setState(() => _otpCooldownRemaining--);
      }
    });
  }

  Future<void> _sendSmsOtp(String? phoneNumber) async {
    if (phoneNumber == null || phoneNumber.trim().isEmpty) {
      setState(() => _phoneMessage = 'Aucun numéro renseigné');
      return;
    }
    if (!_canRequestOtp) return;

    setState(() {
      _phoneSending = true;
      _phoneMessage = null;
    });

    try {
      await ref.read(authNotifierProvider.notifier).sendSmsOtp();
      if (!mounted) return;
      final error = ref.read(authNotifierProvider).whenOrNull(
            failure: (message) => message,
          );
      if (error != null) {
        setState(() => _phoneMessage = error);
        return;
      }
      setState(() {
        _phoneCodeSent = true;
        _otpRequestsThisSession++;
        _phoneMessage = 'Code envoyé. Consulte WhatsApp.';
      });
      _startOtpCooldown();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _phoneMessage = e.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) setState(() => _phoneSending = false);
    }
  }

  Future<void> _verifySmsOtp() async {
    if (_phoneVerifying) return;
    final code = _otpController.text.trim();
    if (!_phoneCodeSent) {
      setState(
        () => _phoneMessage = 'Demande d’abord un code WhatsApp',
      );
      return;
    }
    if (!RegExp(r'^\d{4}$').hasMatch(code)) {
      setState(
        () => _phoneMessage = 'Saisis le code WhatsApp à 4 chiffres',
      );
      return;
    }

    setState(() {
      _phoneVerifying = true;
      _phoneMessage = null;
    });

    try {
      await ref.read(authNotifierProvider.notifier).verifySmsOtp(code);
      if (!mounted) return;
      final error = ref.read(authNotifierProvider).whenOrNull(
            failure: (message) => message,
          );
      setState(() {
        _phoneMessage = error ?? 'Numéro vérifié';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _phoneMessage = e.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) setState(() => _phoneVerifying = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.registrationDraft != null) {
      return _RegistrationOtpPage(draft: widget.registrationDraft!);
    }
    final authState = ref.watch(authNotifierProvider);
    final stateUser = authState.whenOrNull(authenticated: (user) => user);
    final user = stateUser ?? ref.read(sessionManagerProvider).currentUser;
    final failure = authState.whenOrNull(failure: (message) => message);
    final hasEmail = user?.email.trim().isNotEmpty == true;
    final hasPhone = user?.phoneNumber?.trim().isNotEmpty == true;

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
              Text(
                hasEmail
                    ? 'Confirme ton email pour finaliser ton accès.'
                    : 'Confirme ton numéro par WhatsApp pour finaliser ton accès.',
                style: TextStyle(
                  color: AppColors.primary,
                  fontSize: 17,
                  height: 1.3,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: user == null || _contactsSaving
                      ? null
                      : () => _editContacts(user),
                  icon: _contactsSaving
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.edit_outlined),
                  label: Text(
                    _contactsSaving
                        ? 'Enregistrement...'
                        : hasEmail
                            ? 'Modifier mon email'
                            : 'Modifier mon numéro',
                  ),
                ),
              ),
              const SizedBox(height: 18),
              if (hasEmail)
                _VerificationStepCard(
                  title: 'Adresse email',
                  subtitle: user?.email.isNotEmpty == true
                      ? user!.email
                      : 'Aucun email renseigné',
                  verified: user?.emailVerified ?? false,
                  actionLabel: 'Recevoir l’email',
                  isLoading: _emailSending,
                  onPressed: () => _sendVerificationEmail(user?.email),
                  child: (user?.emailVerified ?? false)
                      ? null
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 10),
                            const Text(
                              'Si tu ne trouves pas le message, vérifie aussi le dossier spam ou courrier indésirable.',
                              style: TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 13,
                                height: 1.35,
                              ),
                            ),
                            if (_emailMessage != null) ...[
                              const SizedBox(height: 10),
                              Text(
                                _emailMessage!,
                                style: const TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                            const SizedBox(height: 8),
                            TextButton.icon(
                              onPressed:
                                  _statusRefreshing ? null : _refreshStatus,
                              icon: _statusRefreshing
                                  ? const SizedBox.square(
                                      dimension: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Icon(Icons.refresh_rounded),
                              label: Text(
                                _statusRefreshing
                                    ? 'Actualisation...'
                                    : 'Actualiser le statut',
                              ),
                            ),
                          ],
                        ),
                ),
              if (hasPhone) ...[
                const SizedBox(height: 18),
                _VerificationStepCard(
                  title: 'Vérification par WhatsApp',
                  subtitle: user?.phoneNumber?.isNotEmpty == true
                      ? user!.phoneNumber!
                      : 'Aucun numéro renseigné',
                  verified: user?.phoneVerified ?? false,
                  actionLabel: _otpActionLabel,
                  isLoading: _phoneSending,
                  onPressed: _canRequestOtp
                      ? () => _sendSmsOtp(user?.phoneNumber)
                      : null,
                  child: (user?.phoneVerified ?? false)
                      ? null
                      : Column(
                          children: [
                            const SizedBox(height: 16),
                            AutofillGroup(
                              child: TextField(
                                controller: _otpController,
                                keyboardType: TextInputType.number,
                                textInputAction: TextInputAction.done,
                                autofillHints: const [
                                  AutofillHints.oneTimeCode
                                ],
                                inputFormatters: [
                                  FilteringTextInputFormatter.digitsOnly,
                                  LengthLimitingTextInputFormatter(4),
                                ],
                                maxLength: 4,
                                autocorrect: false,
                                enableSuggestions: false,
                                onChanged: (value) {
                                  if (value.length == 4) {
                                    TextInput.finishAutofillContext();
                                    unawaited(_verifySmsOtp());
                                  }
                                },
                                onSubmitted: (_) => _verifySmsOtp(),
                                decoration: InputDecoration(
                                  counterText: '',
                                  hintText: 'Code WhatsApp',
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
                            ),
                            const SizedBox(height: 12),
                            SizedBox(
                              width: double.infinity,
                              height: 48,
                              child: ElevatedButton(
                                onPressed:
                                    _phoneVerifying ? null : _verifySmsOtp,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.primary,
                                  foregroundColor: AppColors.accent,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                ),
                                child: _phoneVerifying
                                    ? const SizedBox.square(
                                        dimension: 20,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: AppColors.accent,
                                        ),
                                      )
                                    : const Text(
                                        'Valider le code',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w900,
                                        ),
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
                            const SizedBox(height: 8),
                            Text(
                              'Maximum $_maxOtpRequestsPerHour codes par heure, avec 60 secondes entre deux envois. '
                              'Demandes effectuées ici : $_otpRequestsThisSession/$_maxOtpRequestsPerHour.',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 12,
                                height: 1.35,
                              ),
                            ),
                          ],
                        ),
                ),
              ],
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
              if (hasPhone) ...[
                const SizedBox(height: 12),
                const Text(
                  'Un message WhatsApp sera envoyé au numéro associé à ton compte.',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 13,
                    height: 1.3,
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Center(
                child: TextButton.icon(
                  onPressed: _isLeaving ? null : _leaveVerification,
                  icon: _isLeaving
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.logout_rounded),
                  label: Text(
                    _isLeaving ? 'Déconnexion...' : 'Utiliser un autre compte',
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EditContactsSheet extends StatefulWidget {
  final User user;

  const _EditContactsSheet({required this.user});

  @override
  State<_EditContactsSheet> createState() => _EditContactsSheetState();
}

class _EditContactsSheetState extends State<_EditContactsSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _emailController;
  late String _phoneNumber;
  late String _nationalNumber;
  late String _countryCode;
  late String _countryIsoCode;
  bool get _usesEmail => widget.user.email.trim().isNotEmpty;

  @override
  void initState() {
    super.initState();
    _emailController = TextEditingController(text: widget.user.email);
    _phoneNumber = widget.user.phoneNumber ?? '';
    _initializePhoneNumber(_phoneNumber);
  }

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        24,
        24,
        24,
        MediaQuery.viewInsetsOf(context).bottom + 24,
      ),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Modifier mes coordonnées',
                style: TextStyle(
                  color: AppColors.primary,
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 18),
              if (_usesEmail)
                TextFormField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: _inputDecoration('Email'),
                  validator: (value) {
                    final email = value?.trim() ?? '';
                    if (email.isEmpty) return 'L’email est obligatoire';
                    if (!email.contains('@')) return 'Email invalide';
                    return null;
                  },
                )
              else
                IntlPhoneField(
                  initialValue:
                      _nationalNumber.isEmpty ? null : _nationalNumber,
                  initialCountryCode: _countryIsoCode,
                  languageCode: 'fr',
                  disableLengthCheck: true,
                  decoration: _inputDecoration('Téléphone'),
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                  dropdownTextStyle: const TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                  onChanged: (phone) {
                    _nationalNumber = phone.number.trim();
                    _countryCode = phone.countryCode;
                    _rebuildPhoneNumber();
                  },
                  onCountryChanged: (country) {
                    _countryCode = '+${country.fullCountryCode}';
                    _countryIsoCode = country.code;
                    _rebuildPhoneNumber();
                  },
                  validator: (_) {
                    if (_nationalNumber.isEmpty) {
                      return 'Le téléphone est obligatoire';
                    }
                    if (_phoneNumber.isNotEmpty &&
                        !RegExp(r'^\+[1-9]\d{7,14}$').hasMatch(_phoneNumber)) {
                      return 'Numéro international invalide';
                    }
                    return null;
                  },
                ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: () {
                    if (!(_formKey.currentState?.validate() ?? false)) return;
                    Navigator.of(context).pop((
                      email: _usesEmail ? _emailController.text.trim() : '',
                      phone: _usesEmail ? '' : _phoneNumber,
                    ));
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: AppColors.accent,
                  ),
                  child: const Text(
                    'Enregistrer',
                    style: TextStyle(fontWeight: FontWeight.w900),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _rebuildPhoneNumber() {
    _phoneNumber = _nationalNumber.isEmpty
        ? ''
        : '$_countryCode$_nationalNumber'.replaceAll(' ', '');
  }

  void _initializePhoneNumber(String rawPhoneNumber) {
    _countryCode = '+225';
    _countryIsoCode = 'CI';
    _nationalNumber = '';
    if (rawPhoneNumber.trim().isEmpty) return;

    var digits = rawPhoneNumber.replaceAll(RegExp(r'\D'), '');
    if (digits.startsWith('00')) digits = digits.substring(2);

    if (rawPhoneNumber.trim().startsWith('+') ||
        rawPhoneNumber.trim().startsWith('00')) {
      final matchingCountries = countries
          .where((country) => digits.startsWith(country.fullCountryCode))
          .toList()
        ..sort(
          (first, second) => second.fullCountryCode.length
              .compareTo(first.fullCountryCode.length),
        );
      if (matchingCountries.isNotEmpty) {
        final country = matchingCountries.first;
        _countryCode = '+${country.fullCountryCode}';
        _countryIsoCode = country.code;
        _nationalNumber = digits.substring(country.fullCountryCode.length);
        _rebuildPhoneNumber();
        return;
      }
    }

    _nationalNumber = digits;
    _rebuildPhoneNumber();
  }

  InputDecoration _inputDecoration(String label) {
    return InputDecoration(
      labelText: label,
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.primary, width: 2),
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
  final VoidCallback? onPressed;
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
                child: isLoading
                    ? const SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.primary,
                        ),
                      )
                    : Text(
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

class _RegistrationOtpPage extends ConsumerStatefulWidget {
  final RegistrationDraft draft;

  const _RegistrationOtpPage({required this.draft});

  @override
  ConsumerState<_RegistrationOtpPage> createState() =>
      _RegistrationOtpPageState();
}

class _RegistrationOtpPageState extends ConsumerState<_RegistrationOtpPage>
    with WidgetsBindingObserver {
  static const _cooldownSeconds = 60;
  final _controller = TextEditingController();
  final _focusNode = FocusNode();
  late RegistrationDraft _draft;
  Timer? _timer;
  int _cooldown = _cooldownSeconds;
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _draft = widget.draft;
    _syncTemporalState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focusNode.requestFocus();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _syncTemporalState();
  }

  void _syncTemporalState() {
    _timer?.cancel();
    final availableAt = _draft.resendAvailableAt;
    _cooldown = availableAt == null
        ? 0
        : availableAt
            .difference(DateTime.now().toUtc())
            .inSeconds
            .clamp(
              0,
              _cooldownSeconds,
            )
            .toInt();
    if (_draft.isExpired && _error == null) {
      _error = 'Ce code a expiré. Demande un nouveau code.';
    }
    if (mounted) setState(() {});
    if (_cooldown == 0) return;
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return timer.cancel();
      if (_cooldown <= 1) {
        timer.cancel();
        setState(() => _cooldown = 0);
      } else {
        setState(() => _cooldown--);
      }
    });
  }

  Future<void> _verify() async {
    final code = _controller.text;
    if (_draft.isExpired) {
      setState(() => _error = 'Ce code a expiré. Demande un nouveau code.');
      return;
    }
    if (_loading || !RegExp(r'^\d{4}$').hasMatch(code)) {
      setState(() => _error = 'Saisis le code à 4 chiffres');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final repository = ref.read(authRepositoryProvider);
      final verified = _draft.purpose == 'LOGIN'
          ? await repository.verifyLoginOtp(
              challengeId: _draft.challengeId!,
              code: code,
            )
          : await repository.verifyRegistrationOtp(
              challengeId: _draft.challengeId!,
              code: code,
            );
      final resumable =
          await ref.read(pendingOtpServiceProvider).rememberVerified(verified);
      if (!mounted) return;
      if (resumable.purpose == 'LOGIN') {
        context.push(AppRoutes.login, extra: resumable);
      } else {
        context.push(AppRoutes.registerRole, extra: resumable);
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

  Future<void> _resend() async {
    if (_loading || _cooldown > 0) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final repository = ref.read(authRepositoryProvider);
      final renewed = _draft.purpose == 'LOGIN'
          ? await repository.startLoginVerification(
              email: _draft.usesEmail ? _draft.destination : null,
              phoneNumber: _draft.usesPhone ? _draft.destination : null,
            )
          : await repository.startRegistrationVerification(
              email: _draft.usesEmail ? _draft.destination : null,
              phoneNumber: _draft.usesPhone ? _draft.destination : null,
            );
      final resumable =
          await ref.read(pendingOtpServiceProvider).rememberChallenge(renewed);
      if (!mounted) return;
      setState(() {
        _draft = resumable;
        _controller.clear();
        _error = null;
      });
      _syncTemporalState();
      _focusNode.requestFocus();
    } catch (error) {
      if (mounted) {
        setState(
            () => _error = error.toString().replaceFirst('Exception: ', ''));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _cancelVerification() async {
    await ref.read(pendingOtpServiceProvider).clear();
    if (!mounted) return;
    context.go(
      _draft.purpose == 'LOGIN' ? AppRoutes.login : AppRoutes.register,
    );
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final compact = media.size.height < 720 || media.size.width < 360;
    final imageHeight =
        (media.size.height * (compact ? .34 : .39)).clamp(220.0, 340.0);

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
                  onPressed: _cancelVerification,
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
                  compact ? 24 : 34,
                  compact ? 18 : 24,
                  media.viewInsets.bottom + 26,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _draft.purpose == 'LOGIN'
                          ? 'Vérifions ton identité'
                          : 'Commençons ton inscription',
                      style: TextStyle(
                        color: AppColors.primary,
                        fontSize: compact ? 24 : 30,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    SizedBox(height: compact ? 12 : 20),
                    Text(
                      _draft.usesPhone
                          ? 'Saisis le code reçu par WhatsApp'
                          : 'Saisis le code reçu par email',
                      style: TextStyle(
                        color: const Color(0xFFE90B2F),
                        fontSize: compact ? 17 : 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _draft.destination,
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(height: compact ? 20 : 30),
                    GestureDetector(
                      onTap: _focusNode.requestFocus,
                      child: Stack(
                        children: [
                          ValueListenableBuilder<TextEditingValue>(
                            valueListenable: _controller,
                            builder: (context, value, _) {
                              return Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: List.generate(4, (index) {
                                  final digit = index < value.text.length
                                      ? value.text[index]
                                      : '';
                                  return Container(
                                    width: compact ? 58 : 68,
                                    height: compact ? 64 : 76,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(18),
                                      border: Border.all(
                                        color: AppColors.primary,
                                        width: 1.8,
                                      ),
                                    ),
                                    child: Text(
                                      digit,
                                      style: TextStyle(
                                        color: AppColors.primary,
                                        fontSize: compact ? 25 : 30,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                  );
                                }),
                              );
                            },
                          ),
                          Positioned.fill(
                            child: Opacity(
                              opacity: .01,
                              child: TextField(
                                controller: _controller,
                                focusNode: _focusNode,
                                keyboardType: TextInputType.number,
                                autofillHints: const [
                                  AutofillHints.oneTimeCode
                                ],
                                inputFormatters: [
                                  FilteringTextInputFormatter.digitsOnly,
                                  LengthLimitingTextInputFormatter(4),
                                ],
                                onChanged: (value) {
                                  setState(() => _error = null);
                                  if (value.length == 4) {
                                    TextInput.finishAutofillContext();
                                    unawaited(_verify());
                                  }
                                },
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: compact ? 18 : 26),
                    Center(
                      child: TextButton(
                        onPressed: _cooldown == 0 && !_loading ? _resend : null,
                        child: Text(
                          _cooldown > 0
                              ? 'Renvoyer le code dans : $_cooldown secondes'
                              : 'Renvoyer le code',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                    if (_draft.usesEmail)
                      const Center(
                        child: Text(
                          'Pense aussi à vérifier tes spams.',
                          style: TextStyle(color: AppColors.textSecondary),
                        ),
                      ),
                    if (_error != null) ...[
                      const SizedBox(height: 10),
                      Center(
                        child: Text(
                          _error!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Color(0xFFE90B2F),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                    SizedBox(height: compact ? 18 : 28),
                    SizedBox(
                      width: double.infinity,
                      height: compact ? 50 : 56,
                      child: ElevatedButton(
                        onPressed: _loading ? null : _verify,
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
                                  strokeWidth: 2,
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
