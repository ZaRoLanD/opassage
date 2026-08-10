class ArrivalConfirmation {
  final String reservationId;
  final String reservationNumber;
  final String roomName;
  final String establishmentName;
  final String status;
  final double amountToPay;
  final int remainingSeconds;
  final DateTime localDeadline;

  ArrivalConfirmation({
    required this.reservationId,
    required this.reservationNumber,
    required this.roomName,
    required this.establishmentName,
    required this.status,
    required this.amountToPay,
    required this.remainingSeconds,
  }) : localDeadline = DateTime.now().add(
          Duration(seconds: remainingSeconds.clamp(0, 300).toInt()),
        );

  factory ArrivalConfirmation.fromJson(Map<String, dynamic> json) {
    return ArrivalConfirmation(
      reservationId: json['reservationId']?.toString() ?? '',
      reservationNumber: json['reservationNumber']?.toString() ?? '',
      roomName: json['roomName']?.toString() ?? '',
      establishmentName: json['establishmentName']?.toString() ?? '',
      status: json['status']?.toString() ?? '',
      amountToPay: _toDouble(json['amountToPay']),
      remainingSeconds: (json['remainingSeconds'] as num?)?.toInt() ?? 0,
    );
  }

  static double _toDouble(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0;
  }
}
