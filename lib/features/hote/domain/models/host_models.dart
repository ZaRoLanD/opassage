/// Modèles du côté Hôte — parsing manuel (pas de codegen) comme les
/// notifications : les DTOs backend sont simples et stables.

class WalletBalance {
  final double totalBalance;
  final double availableBalance;
  final double reservedBalance;
  final double lockedBalance;

  const WalletBalance({
    required this.totalBalance,
    required this.availableBalance,
    required this.reservedBalance,
    required this.lockedBalance,
  });

  factory WalletBalance.fromJson(Map<String, dynamic> json) => WalletBalance(
        totalBalance: (json['totalBalance'] as num?)?.toDouble() ?? 0,
        availableBalance: (json['availableBalance'] as num?)?.toDouble() ?? 0,
        reservedBalance: (json['reservedBalance'] as num?)?.toDouble() ?? 0,
        lockedBalance: (json['lockedBalance'] as num?)?.toDouble() ?? 0,
      );
}

class HostEstablishment {
  final String id;
  final String name;
  final String? establishmentType;
  final String? city;
  final String? neighborhood;
  final String validationStatus;
  final bool isActive;
  final String? coverPhotoUrl;

  const HostEstablishment({
    required this.id,
    required this.name,
    this.establishmentType,
    this.city,
    this.neighborhood,
    required this.validationStatus,
    required this.isActive,
    this.coverPhotoUrl,
  });

  factory HostEstablishment.fromJson(Map<String, dynamic> json) =>
      HostEstablishment(
        id: json['id'] as String,
        name: json['name'] as String? ?? '—',
        establishmentType: json['establishmentType'] as String?,
        city: json['city'] as String?,
        neighborhood: json['neighborhood'] as String?,
        validationStatus: json['validationStatus'] as String? ?? 'PENDING',
        isActive: json['isActive'] as bool? ?? false,
        coverPhotoUrl: json['coverPhotoUrl'] as String?,
      );
}

class HostReservation {
  final String id;
  final String reservationNumber;
  final String roomName;
  final String? roomCoverPhotoUrl;
  final String? pricingType;
  final String establishmentName;
  final String opasseurName;
  final String? opasseurPhone;
  final String status;
  final DateTime? checkInAt;
  final DateTime? checkOutAt;
  final double totalAmount;
  final double paidAmount;
  final String? paymentStatus;
  final DateTime? createdAt;

  const HostReservation({
    required this.id,
    required this.reservationNumber,
    required this.roomName,
    this.roomCoverPhotoUrl,
    this.pricingType,
    required this.establishmentName,
    required this.opasseurName,
    this.opasseurPhone,
    required this.status,
    this.checkInAt,
    this.checkOutAt,
    required this.totalAmount,
    required this.paidAmount,
    this.paymentStatus,
    this.createdAt,
  });

  factory HostReservation.fromJson(Map<String, dynamic> json) =>
      HostReservation(
        id: json['id'] as String,
        reservationNumber: json['reservationNumber'] as String? ?? '—',
        roomName: json['roomName'] as String? ?? '—',
        roomCoverPhotoUrl: json['roomCoverPhotoUrl'] as String?,
        pricingType: json['pricingType'] as String?,
        establishmentName: json['establishmentName'] as String? ?? '—',
        opasseurName: json['opasseurName'] as String? ?? 'Client',
        opasseurPhone: json['opasseurPhone'] as String?,
        status: json['status'] as String? ?? 'PENDING',
        checkInAt: DateTime.tryParse(json['checkInAt'] as String? ?? ''),
        checkOutAt: DateTime.tryParse(json['checkOutAt'] as String? ?? ''),
        totalAmount: (json['totalAmount'] as num?)?.toDouble() ?? 0,
        paidAmount: (json['paidAmount'] as num?)?.toDouble() ?? 0,
        paymentStatus: json['paymentStatus'] as String?,
        createdAt: DateTime.tryParse(json['createdAt'] as String? ?? ''),
      );

  bool get isPending => status == 'PENDING';
}

class HostStats {
  final Map<String, int> byStatus;

  const HostStats(this.byStatus);

  factory HostStats.fromJson(Map<String, dynamic> json) => HostStats(
        json.map((k, v) => MapEntry(k, (v as num?)?.toInt() ?? 0)),
      );

  int get total => byStatus['TOTAL'] ?? 0;
  int of(String status) => byStatus[status] ?? 0;

  int get confirmed =>
      of('CONFIRMED') + of('CHECKED_IN') + of('COMPLETED');
  int get pending => of('PENDING');
  int get approved => of('APPROVED');
  int get rejected => of('REJECTED');

  /// Taux d'acceptation : approuvées+ / (reçues traitées).
  int? get acceptanceRate {
    final accepted = approved + confirmed;
    final handled = accepted + rejected;
    if (handled == 0) return null;
    return ((accepted / handled) * 100).round();
  }
}
