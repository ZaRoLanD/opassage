class PasswordResetChallenge {
  final String challengeId;
  final String channel;
  final int expiresInSeconds;
  final String? resetToken;

  const PasswordResetChallenge({
    required this.challengeId,
    required this.channel,
    required this.expiresInSeconds,
    this.resetToken,
  });

  factory PasswordResetChallenge.fromJson(Map<String, dynamic> json) {
    return PasswordResetChallenge(
      challengeId: json['challengeId']?.toString() ?? '',
      channel: json['channel']?.toString() ?? '',
      expiresInSeconds: (json['expiresInSeconds'] as num?)?.toInt() ?? 0,
      resetToken: json['resetToken']?.toString(),
    );
  }
}
