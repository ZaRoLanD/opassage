class VerificationStatus {
  final bool emailVerified;
  final bool phoneVerified;
  final bool isVerified;

  const VerificationStatus({
    required this.emailVerified,
    required this.phoneVerified,
    required this.isVerified,
  });

  factory VerificationStatus.fromJson(Map<String, dynamic> json) {
    return VerificationStatus(
      emailVerified: json['emailVerified'] as bool? ?? false,
      phoneVerified: json['phoneVerified'] as bool? ?? false,
      isVerified: json['isVerified'] as bool? ?? false,
    );
  }
}
