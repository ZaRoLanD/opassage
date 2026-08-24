class SponsorshipPeriod {
  final int year;
  final int month;
  final String? roomId;

  const SponsorshipPeriod({
    required this.year,
    required this.month,
    this.roomId,
  });

  @override
  bool operator ==(Object other) =>
      other is SponsorshipPeriod &&
      other.year == year &&
      other.month == month &&
      other.roomId == roomId;

  @override
  int get hashCode => Object.hash(year, month, roomId);
}

class SponsorshipAvailability {
  final int position;
  final int year;
  final int month;
  final double price;
  final bool available;
  final String scope;
  final String targetCity;

  const SponsorshipAvailability({
    required this.position,
    required this.year,
    required this.month,
    required this.price,
    required this.available,
    required this.scope,
    required this.targetCity,
  });

  factory SponsorshipAvailability.fromJson(Map<String, dynamic> json) =>
      SponsorshipAvailability(
        position: (json['position'] as num?)?.toInt() ?? 0,
        year: (json['year'] as num?)?.toInt() ?? 0,
        month: (json['month'] as num?)?.toInt() ?? 0,
        price: (json['price'] as num?)?.toDouble() ?? 0,
        available: json['available'] as bool? ?? false,
        scope: json['scope']?.toString() ?? 'CITY',
        targetCity: json['targetCity']?.toString() ?? '',
      );
}

class HostSponsorship {
  final String id;
  final String roomName;
  final String establishmentName;
  final int position;
  final int year;
  final int month;
  final double amount;
  final String status;
  final String provider;
  final String scope;
  final String targetCity;
  final String paymentReference;
  final String? paymentUrl;
  final DateTime? expiresAt;
  final DateTime? paidAt;
  final DateTime? createdAt;

  const HostSponsorship({
    required this.id,
    required this.roomName,
    required this.establishmentName,
    required this.position,
    required this.year,
    required this.month,
    required this.amount,
    required this.status,
    required this.provider,
    required this.scope,
    required this.targetCity,
    required this.paymentReference,
    this.paymentUrl,
    this.expiresAt,
    this.paidAt,
    this.createdAt,
  });

  factory HostSponsorship.fromJson(Map<String, dynamic> json) =>
      HostSponsorship(
        id: json['id']?.toString() ?? '',
        roomName: json['roomName']?.toString() ?? '',
        establishmentName: json['establishmentName']?.toString() ?? '',
        position: (json['position'] as num?)?.toInt() ?? 0,
        year: (json['year'] as num?)?.toInt() ?? 0,
        month: (json['month'] as num?)?.toInt() ?? 0,
        amount: (json['amount'] as num?)?.toDouble() ?? 0,
        status: json['status']?.toString() ?? '',
        provider: json['provider']?.toString() ?? '',
        scope: json['scope']?.toString() ?? 'CITY',
        targetCity: json['targetCity']?.toString() ?? '',
        paymentReference: json['paymentReference']?.toString() ?? '',
        paymentUrl: json['paymentUrl']?.toString(),
        expiresAt: DateTime.tryParse(json['expiresAt']?.toString() ?? ''),
        paidAt: DateTime.tryParse(json['paidAt']?.toString() ?? ''),
        createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? ''),
      );
}
