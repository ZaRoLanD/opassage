import 'package:opassage/shared/models/user_role.dart';

class RegistrationDraft {
  final String channel;
  final String destination;
  final String purpose;
  final String? challengeId;
  final String? verificationToken;
  final DateTime? expiresAt;
  final DateTime? resendAvailableAt;

  const RegistrationDraft({
    required this.channel,
    required this.destination,
    this.purpose = 'REGISTRATION',
    this.challengeId,
    this.verificationToken,
    this.expiresAt,
    this.resendAvailableAt,
  });

  bool get usesEmail => channel == 'EMAIL' || channel == 'GOOGLE';
  bool get usesPhone => channel == 'SMS';
  bool get isVerified => verificationToken?.isNotEmpty == true;
  bool get isExpired =>
      !isVerified &&
      expiresAt != null &&
      !expiresAt!.isAfter(DateTime.now().toUtc());

  RegistrationDraft copyWith({
    String? challengeId,
    String? verificationToken,
    DateTime? expiresAt,
    DateTime? resendAvailableAt,
  }) {
    return RegistrationDraft(
      channel: channel,
      destination: destination,
      purpose: purpose,
      challengeId: challengeId ?? this.challengeId,
      verificationToken: verificationToken ?? this.verificationToken,
      expiresAt: expiresAt ?? this.expiresAt,
      resendAvailableAt: resendAvailableAt ?? this.resendAvailableAt,
    );
  }

  factory RegistrationDraft.fromJson(Map<String, dynamic> json) {
    final expiresInSeconds = int.tryParse(
      json['expiresInSeconds']?.toString() ?? '',
    );
    final explicitExpiry = DateTime.tryParse(
      json['expiresAt']?.toString() ?? '',
    )?.toUtc();
    return RegistrationDraft(
      channel: json['channel']?.toString() ?? '',
      destination: json['destination']?.toString() ?? '',
      purpose: json['purpose']?.toString() ?? 'REGISTRATION',
      challengeId: json['challengeId']?.toString(),
      verificationToken: json['verificationToken']?.toString(),
      expiresAt: explicitExpiry ??
          (expiresInSeconds != null && expiresInSeconds > 0
              ? DateTime.now().toUtc().add(Duration(seconds: expiresInSeconds))
              : null),
      resendAvailableAt: DateTime.tryParse(
        json['resendAvailableAt']?.toString() ?? '',
      )?.toUtc(),
    );
  }

  Map<String, dynamic> toJson() => {
        'channel': channel,
        'destination': destination,
        'purpose': purpose,
        if (challengeId != null) 'challengeId': challengeId,
        if (verificationToken != null) 'verificationToken': verificationToken,
        if (expiresAt != null)
          'expiresAt': expiresAt!.toUtc().toIso8601String(),
        if (resendAvailableAt != null)
          'resendAvailableAt': resendAvailableAt!.toUtc().toIso8601String(),
      };
}

class RegistrationDetails {
  final RegistrationDraft draft;
  final UserRole role;

  const RegistrationDetails({required this.draft, required this.role});
}
