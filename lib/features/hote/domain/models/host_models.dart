/// Modèles du côté Hôte — parsing manuel (pas de codegen) comme les
/// notifications : les DTOs backend sont simples et stables.

library;

class QrCheckInPreview {
  final String reservationId;
  final String reservationNumber;
  final String opasseurName;
  final String? opasseurPseudonym;
  final bool? premiumClient;
  final String? opasseurPhone;
  final String? opasseurPhotoUrl;
  final String establishmentName;
  final String roomName;
  final String? pricingType;
  final String? reservationType;
  final int guestCount;
  final DateTime checkInAt;
  final DateTime checkOutAt;
  final double totalAmount;
  final double depositAmount;
  final double paidAmount;
  final double remainingAmount;
  final String? specialRequests;

  const QrCheckInPreview({
    required this.reservationId,
    required this.reservationNumber,
    required this.opasseurName,
    this.opasseurPseudonym,
    this.premiumClient,
    this.opasseurPhone,
    this.opasseurPhotoUrl,
    required this.establishmentName,
    required this.roomName,
    this.pricingType,
    this.reservationType,
    required this.guestCount,
    required this.checkInAt,
    required this.checkOutAt,
    required this.totalAmount,
    required this.depositAmount,
    required this.paidAmount,
    required this.remainingAmount,
    this.specialRequests,
  });

  factory QrCheckInPreview.fromJson(Map<String, dynamic> json) {
    DateTime date(String key) =>
        DateTime.tryParse(json[key]?.toString() ?? '') ?? DateTime.now();
    double amount(String key) => (json[key] as num?)?.toDouble() ?? 0;

    return QrCheckInPreview(
      reservationId: json['reservationId']?.toString() ?? '',
      reservationNumber: json['reservationNumber']?.toString() ?? '',
      opasseurName: json['opasseurName']?.toString() ?? '',
      opasseurPseudonym: json['opasseurPseudonym']?.toString(),
      premiumClient: json['premiumClient'] as bool?,
      opasseurPhone: json['opasseurPhone']?.toString(),
      opasseurPhotoUrl: json['opasseurPhotoUrl']?.toString(),
      establishmentName: json['establishmentName']?.toString() ?? '',
      roomName: json['roomName']?.toString() ?? '',
      pricingType: json['pricingType']?.toString(),
      reservationType: json['reservationType']?.toString(),
      guestCount: (json['guestCount'] as num?)?.toInt() ?? 1,
      checkInAt: date('checkInAt'),
      checkOutAt: date('checkOutAt'),
      totalAmount: amount('totalAmount'),
      depositAmount: amount('depositAmount'),
      paidAmount: amount('paidAmount'),
      remainingAmount: amount('remainingAmount'),
      specialRequests: json['specialRequests']?.toString(),
    );
  }
}

class WalletBalance {
  final double totalBalance;
  final double availableBalance;
  final double reservedBalance;
  final double lockedBalance;

  /// Variation en % des revenus du mois vs le mois dernier
  /// (null si rien à comparer).
  final int? monthlyTrendPct;

  const WalletBalance({
    required this.totalBalance,
    required this.availableBalance,
    required this.reservedBalance,
    required this.lockedBalance,
    this.monthlyTrendPct,
  });

  factory WalletBalance.fromJson(Map<String, dynamic> json) => WalletBalance(
        totalBalance: (json['totalBalance'] as num?)?.toDouble() ?? 0,
        availableBalance: (json['availableBalance'] as num?)?.toDouble() ?? 0,
        reservedBalance: (json['reservedBalance'] as num?)?.toDouble() ?? 0,
        lockedBalance: (json['lockedBalance'] as num?)?.toDouble() ?? 0,
        monthlyTrendPct: (json['monthlyTrendPct'] as num?)?.toInt(),
      );
}

/// Une ligne du relevé wallet — recharge d'acompte, retrait, remboursement...
class WalletTransaction {
  final String id;
  final String transactionType;
  final double amount;
  final String? reference;
  final String? description;
  final String? reservationId;
  final String? reservationNumber;
  final DateTime createdAt;

  const WalletTransaction({
    required this.id,
    required this.transactionType,
    required this.amount,
    this.reference,
    this.description,
    this.reservationId,
    this.reservationNumber,
    required this.createdAt,
  });

  factory WalletTransaction.fromJson(Map<String, dynamic> json) {
    return WalletTransaction(
      id: json['id']?.toString() ?? '',
      transactionType: json['transactionType']?.toString() ?? '',
      amount: (json['amount'] as num?)?.toDouble() ?? 0,
      reference: json['reference']?.toString(),
      description: json['description']?.toString(),
      reservationId: json['reservationId']?.toString(),
      reservationNumber: json['reservationNumber']?.toString(),
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '') ??
          DateTime.now(),
    );
  }
}

class WithdrawalMethod {
  final String id;
  final String code;
  final String displayName;
  final String? logoUrl;
  final String type;
  final double? minAmount;
  final double? maxAmount;
  final String? instructions;

  const WithdrawalMethod({
    required this.id,
    required this.code,
    required this.displayName,
    required this.type,
    this.logoUrl,
    this.minAmount,
    this.maxAmount,
    this.instructions,
  });

  factory WithdrawalMethod.fromJson(Map<String, dynamic> json) {
    return WithdrawalMethod(
      id: json['id']?.toString() ?? '',
      code: json['code']?.toString() ?? '',
      displayName: json['displayName']?.toString() ?? '',
      logoUrl: json['logoUrl']?.toString(),
      type: json['type']?.toString() ?? '',
      minAmount: (json['minAmount'] as num?)?.toDouble(),
      maxAmount: (json['maxAmount'] as num?)?.toDouble(),
      instructions: json['instructions']?.toString(),
    );
  }

  bool get isBankTransfer => code == 'BANK_TRANSFER';
  bool get isMobileMoney => !isBankTransfer;
}

class WithdrawalProfile {
  final bool configured;
  final String? provider;
  final String? accountHolderName;
  final String? phoneNumber;
  final String? bankName;
  final String? ribIban;
  final bool locked;
  final DateTime? lockedAt;
  final DateTime? lockedUntil;
  final int remainingDays;

  const WithdrawalProfile({
    required this.configured,
    this.provider,
    this.accountHolderName,
    this.phoneNumber,
    this.bankName,
    this.ribIban,
    required this.locked,
    this.lockedAt,
    this.lockedUntil,
    required this.remainingDays,
  });

  factory WithdrawalProfile.fromJson(Map<String, dynamic> json) =>
      WithdrawalProfile(
        configured: json['configured'] == true,
        provider: json['provider']?.toString(),
        accountHolderName: json['accountHolderName']?.toString(),
        phoneNumber: json['phoneNumber']?.toString(),
        bankName: json['bankName']?.toString(),
        ribIban: json['ribIban']?.toString(),
        locked: json['locked'] == true,
        lockedAt: DateTime.tryParse(json['lockedAt']?.toString() ?? ''),
        lockedUntil: DateTime.tryParse(json['lockedUntil']?.toString() ?? ''),
        remainingDays: (json['remainingDays'] as num?)?.toInt() ?? 0,
      );
}

class HostEstablishment {
  final String id;
  final String name;
  final String? description;
  final String? establishmentType;
  final String? phoneNumber;
  final String? email;
  final String? country;
  final String? city;
  final String? neighborhood;
  final String? address;
  final int? totalRooms;
  final int? totalResidences;
  final String validationStatus;
  final String? validationComment;
  final String? validatedByName;
  final DateTime? validatedAt;
  final bool isActive;
  final String? coverPhotoUrl;
  final List<String> photoUrls;
  final List<String> features;

  const HostEstablishment({
    required this.id,
    required this.name,
    this.description,
    this.establishmentType,
    this.phoneNumber,
    this.email,
    this.country,
    this.city,
    this.neighborhood,
    this.address,
    this.totalRooms,
    this.totalResidences,
    required this.validationStatus,
    this.validationComment,
    this.validatedByName,
    this.validatedAt,
    required this.isActive,
    this.coverPhotoUrl,
    this.photoUrls = const [],
    this.features = const [],
  });

  factory HostEstablishment.fromJson(Map<String, dynamic> json) {
    final photos =
        (json['photos'] as List?)?.whereType<Map<String, dynamic>>().toList() ??
            const <Map<String, dynamic>>[];
    final photoUrls = photos
        .map((p) => p['photoUrl']?.toString() ?? '')
        .where((url) => url.isNotEmpty)
        .toList(growable: false);
    final coverPhotoUrl = json['coverPhotoUrl'] as String? ??
        (photoUrls.isNotEmpty ? photoUrls.first : null);

    return HostEstablishment(
      id: json['id'] as String,
      name: json['name'] as String? ?? '—',
      description: json['description'] as String?,
      establishmentType: json['establishmentType'] as String?,
      phoneNumber: json['phoneNumber'] as String?,
      email: json['email'] as String?,
      country: json['country'] as String?,
      city: json['city'] as String?,
      neighborhood: json['neighborhood'] as String?,
      address: json['address'] as String?,
      totalRooms: (json['totalRooms'] as num?)?.toInt(),
      totalResidences: (json['totalResidences'] as num?)?.toInt(),
      validationStatus: json['validationStatus'] as String? ?? 'PENDING',
      validationComment: json['validationComment'] as String?,
      validatedByName: json['validatedByName'] as String?,
      validatedAt: DateTime.tryParse(json['validatedAt']?.toString() ?? ''),
      isActive: json['isActive'] as bool? ?? false,
      coverPhotoUrl: coverPhotoUrl,
      photoUrls: photoUrls,
      features: (json['features'] as List?)
              ?.whereType<Map<String, dynamic>>()
              .map((f) => f['featureName']?.toString() ?? '')
              .where((name) => name.isNotEmpty)
              .toList(growable: false) ??
          const [],
    );
  }
}

class HostReservation {
  final String id;
  final String reservationNumber;
  final String roomName;
  final String? roomCoverPhotoUrl;
  final String? pricingType;
  final String establishmentName;
  final String? establishmentType;
  final String? city;
  final String? neighborhood;
  final int? totalRooms;
  final List<String> roomFeatures;
  final String opasseurName;
  final String? opasseurPhone;
  final String status;
  final DateTime? checkInAt;
  final DateTime? checkOutAt;
  final double totalAmount;
  final double? unitPrice;
  final double paidAmount;
  final double? depositAmount;
  final String? paymentStatus;
  final bool hostReviewSubmitted;
  final DateTime? createdAt;

  const HostReservation({
    required this.id,
    required this.reservationNumber,
    required this.roomName,
    this.roomCoverPhotoUrl,
    this.pricingType,
    required this.establishmentName,
    this.establishmentType,
    this.city,
    this.neighborhood,
    this.totalRooms,
    this.roomFeatures = const [],
    required this.opasseurName,
    this.opasseurPhone,
    required this.status,
    this.checkInAt,
    this.checkOutAt,
    required this.totalAmount,
    this.unitPrice,
    required this.paidAmount,
    this.depositAmount,
    this.paymentStatus,
    this.hostReviewSubmitted = false,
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
        establishmentType: json['establishmentType'] as String?,
        city: json['city'] as String?,
        neighborhood: json['neighborhood'] as String?,
        totalRooms: (json['totalRooms'] as num?)?.toInt(),
        roomFeatures: (json['roomFeatures'] as List<dynamic>?)
                ?.whereType<String>()
                .toList() ??
            const [],
        opasseurName: json['opasseurName'] as String? ?? 'Client',
        opasseurPhone: json['opasseurPhone'] as String?,
        status: json['status'] as String? ?? 'PENDING',
        checkInAt: DateTime.tryParse(json['checkInAt'] as String? ?? ''),
        checkOutAt: DateTime.tryParse(json['checkOutAt'] as String? ?? ''),
        totalAmount: (json['totalAmount'] as num?)?.toDouble() ?? 0,
        unitPrice: (json['unitPrice'] as num?)?.toDouble(),
        paidAmount: (json['paidAmount'] as num?)?.toDouble() ?? 0,
        depositAmount: (json['depositAmount'] as num?)?.toDouble(),
        paymentStatus: json['paymentStatus'] as String?,
        hostReviewSubmitted: json['hostReviewSubmitted'] as bool? ?? false,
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

  int get allTimeReceived => of('ALL_TIME_RECEIVED');
  int get allTimeAccepted => of('ALL_TIME_ACCEPTED');
  int get allTimeConfirmed => of('ALL_TIME_CONFIRMED');
  int get allTimeProvided => of('ALL_TIME_PROVIDED');

  /// Réservations confirmées : le client a payé son acompte.
  int get confirmedPaid =>
      allTimeConfirmed > 0 ? allTimeConfirmed : of('CONFIRMED');

  /// Réservations fournies : le QR a été scanné (séjour en cours
  /// ou terminé).
  int get fulfilled => allTimeProvided > 0
      ? allTimeProvided
      : of('CHECKED_IN') + of('COMPLETED');

  /// Commandes reçues : total historique reçu par l'hôte.
  int get pending => allTimeReceived > 0 ? allTimeReceived : of('PENDING');

  /// Commandes acceptées : total historique accepté par l'hôte.
  int get approved => allTimeAccepted > 0 ? allTimeAccepted : of('APPROVED');

  int get rejected => of('REJECTED');

  /// Taux d'acceptation global : ALL_TIME_ACCEPTED / ALL_TIME_RECEIVED.
  int? get acceptanceRate {
    final allTimeRate = of('ALL_TIME_ACCEPTANCE_RATE');
    if (allTimeRate > 0 || allTimeReceived > 0) return allTimeRate;

    final accepted = approved + confirmedPaid + fulfilled;
    final handled = accepted + rejected;
    if (handled == 0) return null;
    return ((accepted / handled) * 100).round();
  }
}

/// Chambre de l'hôte (page « Liste des espaces ») — projection du
/// RoomResponse backend.
class HostDashboard {
  final WalletBalance wallet;
  final HostStats stats;
  final List<HostEstablishment> establishments;

  const HostDashboard({
    required this.wallet,
    required this.stats,
    required this.establishments,
  });

  factory HostDashboard.fromJson(Map<String, dynamic> json) => HostDashboard(
        wallet: WalletBalance.fromJson(
          json['wallet'] as Map<String, dynamic>? ?? const {},
        ),
        stats: HostStats.fromJson(
          json['stats'] as Map<String, dynamic>? ?? const {},
        ),
        establishments: (json['establishments'] as List?)
                ?.whereType<Map<String, dynamic>>()
                .map(HostEstablishment.fromJson)
                .toList(growable: false) ??
            const [],
      );
}

class HostRoom {
  final String id;
  final String name;
  final String establishmentName;
  final String? establishmentType;
  final String? city;
  final String? neighborhood;
  final int capacity;
  final int? numberOfPieces;
  final bool isAvailable;
  final bool isSponsored;
  final String? description;
  final String? coverPhotoUrl;
  final List<String> features;
  final List<HostRoomPricing> pricings;
  final double? averageRating;
  final int reviewCount;

  const HostRoom({
    required this.id,
    required this.name,
    required this.establishmentName,
    this.establishmentType,
    this.city,
    this.neighborhood,
    required this.capacity,
    this.numberOfPieces,
    required this.isAvailable,
    this.isSponsored = false,
    this.description,
    this.coverPhotoUrl,
    required this.features,
    required this.pricings,
    this.averageRating,
    this.reviewCount = 0,
  });

  factory HostRoom.fromJson(Map<String, dynamic> json) {
    final photos =
        (json['photos'] as List?)?.whereType<Map<String, dynamic>>().toList() ??
            <Map<String, dynamic>>[];
    photos.sort((a, b) => ((a['displayOrder'] as num?)?.toInt() ?? 0)
        .compareTo((b['displayOrder'] as num?)?.toInt() ?? 0));

    return HostRoom(
      id: json['id'] as String,
      name: json['name'] as String? ?? '—',
      establishmentName: json['establishmentName'] as String? ?? '—',
      establishmentType: json['establishmentType'] as String?,
      city: json['city'] as String?,
      neighborhood: json['neighborhood'] as String?,
      capacity: (json['capacity'] as num?)?.toInt() ?? 1,
      numberOfPieces: (json['numberOfPieces'] as num?)?.toInt(),
      isAvailable: json['isAvailable'] as bool? ?? true,
      isSponsored: json['isSponsored'] as bool? ?? false,
      description: json['description'] as String?,
      coverPhotoUrl:
          photos.isNotEmpty ? photos.first['photoUrl'] as String? : null,
      features: (json['features'] as List?)
              ?.whereType<Map<String, dynamic>>()
              .expand((feature) => [
                    feature['featureName']?.toString() ?? '',
                    feature['featureOptionValue']?.toString() ?? '',
                  ])
              .where((name) => name.isNotEmpty)
              .toSet()
              .toList() ??
          const [],
      pricings: (json['pricings'] as List?)
              ?.whereType<Map<String, dynamic>>()
              .map(HostRoomPricing.fromJson)
              .toList() ??
          const [],
      averageRating: (json['averageRating'] as num?)?.toDouble(),
      reviewCount: (json['reviewCount'] as num?)?.toInt() ?? 0,
    );
  }

  /// Tarif mis en avant selon l'ordre historique de l'interface hôte.
  HostRoomPricing? get mainPricing {
    for (final type in ['REPOS', 'HALF_DAY', 'SHORT_STAY', 'LONG_STAY']) {
      final matching = pricings.where((p) => p.pricingType == type).toList()
        ..sort(HostRoomPricing.compareDisplayOrder);
      if (matching.isNotEmpty) return matching.first;
    }
    return pricings.isNotEmpty ? pricings.first : null;
  }

  List<HostRoomPricing> get displayPricings {
    final displayed = <HostRoomPricing>[];
    for (final type in ['REPOS', 'HALF_DAY', 'SHORT_STAY', 'LONG_STAY']) {
      final matching = pricings.where((p) => p.pricingType == type).toList()
        ..sort(HostRoomPricing.compareDisplayOrder);
      if (matching.isEmpty) continue;
      displayed.addAll(type == 'HALF_DAY' ? matching : [matching.first]);
    }
    return displayed;
  }

  /// Les seuls équipements mis en avant dans le card de la liste hôte.
  /// Une option (par exemple « Lit double ») est traitée comme un équipement
  /// affichable au même titre que le nom principal de la caractéristique.
  List<String> get cardFeatures {
    const allowed = <String, Set<String>>{
      'Wi-Fi': {'wifi', 'wi fi'},
      'Climatisation': {
        'climatisation',
        'climatiseur',
        'air conditionne',
      },
      'TV': {'tv', 'television', 'televiseur'},
      'Douche': {'douche'},
      'Lit double': {'lit double'},
    };
    final normalized = features.map(_normalizeFeatureLabel).toSet();

    return allowed.entries
        .where((entry) => entry.value.any(normalized.contains))
        .map((entry) => entry.key)
        .toList(growable: false);
  }

  static String _normalizeFeatureLabel(String value) {
    return value
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[éèêë]'), 'e')
        .replaceAll(RegExp(r'[àâä]'), 'a')
        .replaceAll(RegExp(r'[îï]'), 'i')
        .replaceAll(RegExp(r'[ôö]'), 'o')
        .replaceAll(RegExp(r'[ùûü]'), 'u')
        .replaceAll(RegExp(r'[^a-z0-9]+'), ' ')
        .trim();
  }
}

class HostRoomPricing {
  final String pricingType;
  final int durationValue;
  final String? startTime;
  final String? endTime;
  final double weekdayPrice;
  final double weekendPrice;

  const HostRoomPricing({
    required this.pricingType,
    this.durationValue = 1,
    this.startTime,
    this.endTime,
    required this.weekdayPrice,
    required this.weekendPrice,
  });

  factory HostRoomPricing.fromJson(Map<String, dynamic> json) =>
      HostRoomPricing(
        pricingType: json['pricingType'] as String? ?? '',
        durationValue: (json['durationValue'] as num?)?.toInt() ?? 1,
        startTime: json['startTime'] as String?,
        endTime: json['endTime'] as String?,
        weekdayPrice: (json['weekdayPrice'] as num?)?.toDouble() ?? 0,
        weekendPrice: (json['weekendPrice'] as num?)?.toDouble() ?? 0,
      );

  String get unitLabel => switch (pricingType) {
        'REPOS' => '/ heure',
        'HALF_DAY' => '/ ${timeRangeLabel ?? 'créneau'}',
        'LONG_STAY' => '/ $durationValue nuits',
        _ => '/ nuit',
      };

  String? get timeRangeLabel {
    if (startTime == null || endTime == null) return null;
    return '${_shortTime(startTime!)}-${_shortTime(endTime!)}';
  }

  static int compareDisplayOrder(HostRoomPricing a, HostRoomPricing b) {
    final startCompare = (a.startTime ?? '').compareTo(b.startTime ?? '');
    if (startCompare != 0) return startCompare;
    return a.durationValue.compareTo(b.durationValue);
  }

  static String _shortTime(String value) {
    final parts = value.split(':');
    if (parts.length < 2) return value;
    final hour = parts[0].padLeft(2, '0');
    final minute = parts[1].padLeft(2, '0');
    return minute == '00' ? '${hour}h' : '${hour}h$minute';
  }
}

/// Équipement sélectionnable pour un établissement (module features).
class EstablishmentFeatureOption {
  final String id;
  final String categoryId;
  final String name;
  final String categoryName;
  final String valueType;
  final List<RoomFeatureChoice> options;

  const EstablishmentFeatureOption({
    required this.id,
    required this.categoryId,
    required this.name,
    required this.categoryName,
    required this.valueType,
    required this.options,
  });

  factory EstablishmentFeatureOption.fromJson(Map<String, dynamic> json) =>
      EstablishmentFeatureOption(
        id: json['id'] as String,
        categoryId: json['categoryId'] as String? ?? '',
        name: json['name'] as String? ?? '—',
        categoryName: json['categoryName'] as String? ?? 'Équipements',
        valueType: json['valueType'] as String? ?? 'BOOLEAN',
        options: (json['options'] as List?)
                ?.whereType<Map<String, dynamic>>()
                .map(RoomFeatureChoice.fromJson)
                .toList(growable: false) ??
            const [],
      );
}

class RoomFeatureOption {
  final String id;
  final String categoryId;
  final String categoryName;
  final String name;
  final String valueType;
  final List<RoomFeatureChoice> options;

  const RoomFeatureOption({
    required this.id,
    required this.categoryId,
    required this.categoryName,
    required this.name,
    required this.valueType,
    required this.options,
  });

  factory RoomFeatureOption.fromJson(Map<String, dynamic> json) =>
      RoomFeatureOption(
        id: json['id'] as String,
        categoryId: json['categoryId'] as String? ?? '',
        categoryName: json['categoryName'] as String? ?? 'Equipements',
        name: json['name'] as String? ?? '-',
        valueType: json['valueType'] as String? ?? 'BOOLEAN',
        options: (json['options'] as List?)
                ?.whereType<Map<String, dynamic>>()
                .map(RoomFeatureChoice.fromJson)
                .toList(growable: false) ??
            const [],
      );
}

class RoomFeatureChoice {
  final String id;
  final String value;

  const RoomFeatureChoice({
    required this.id,
    required this.value,
  });

  factory RoomFeatureChoice.fromJson(Map<String, dynamic> json) =>
      RoomFeatureChoice(
        id: json['id'] as String,
        value: json['value'] as String? ?? '',
      );
}
