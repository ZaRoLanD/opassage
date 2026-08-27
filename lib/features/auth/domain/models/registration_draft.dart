import 'package:opassage/shared/models/user_role.dart';

class RegistrationDraft {
  final String channel;
  final String destination;
  final String purpose;
  final String? challengeId;
  final String? verificationToken;

  const RegistrationDraft({
    required this.channel,
    required this.destination,
    this.purpose = 'REGISTRATION',
    this.challengeId,
    this.verificationToken,
  });

  bool get usesEmail => channel == 'EMAIL' || channel == 'GOOGLE';
  bool get usesPhone => channel == 'SMS';
  bool get isVerified => verificationToken?.isNotEmpty == true;

  RegistrationDraft copyWith({
    String? challengeId,
    String? verificationToken,
  }) {
    return RegistrationDraft(
      channel: channel,
      destination: destination,
      purpose: purpose,
      challengeId: challengeId ?? this.challengeId,
      verificationToken: verificationToken ?? this.verificationToken,
    );
  }

  factory RegistrationDraft.fromJson(Map<String, dynamic> json) {
    return RegistrationDraft(
      channel: json['channel']?.toString() ?? '',
      destination: json['destination']?.toString() ?? '',
      purpose: json['purpose']?.toString() ?? 'REGISTRATION',
      challengeId: json['challengeId']?.toString(),
      verificationToken: json['verificationToken']?.toString(),
    );
  }
}

class RegistrationDetails {
  final RegistrationDraft draft;
  final UserRole role;

  const RegistrationDetails({required this.draft, required this.role});
}
