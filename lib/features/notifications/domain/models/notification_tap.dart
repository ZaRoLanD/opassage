import 'dart:convert';

class NotificationTap {
  static const notificationsPayload = 'opassage://notifications';

  final String? type;
  final String? referenceId;
  final String? referenceType;
  final bool openNotifications;

  const NotificationTap({
    this.type,
    this.referenceId,
    this.referenceType,
    this.openNotifications = false,
  });

  factory NotificationTap.fromRemoteData(Map<String, dynamic> data) {
    return NotificationTap(
      type: _normalized(data['type']),
      referenceId: _text(data['referenceId']),
      referenceType: _normalized(data['referenceType']),
    );
  }

  static NotificationTap? fromPayload(String? payload) {
    final value = payload?.trim();
    if (value == null || value.isEmpty) return null;
    if (value == notificationsPayload || value == 'notifications') {
      return const NotificationTap(openNotifications: true);
    }

    try {
      final decoded = jsonDecode(value);
      if (decoded is Map) {
        return NotificationTap.fromRemoteData(
          decoded.map((key, value) => MapEntry(key.toString(), value)),
        );
      }
    } on FormatException {
      // Compatibilité avec les anciennes notifications qui ne contenaient
      // que l'identifiant de réservation dans le payload.
    }

    return NotificationTap(
      referenceId: value,
      referenceType: 'RESERVATION',
    );
  }

  String toPayload() => jsonEncode({
        if (type != null) 'type': type,
        if (referenceId != null) 'referenceId': referenceId,
        if (referenceType != null) 'referenceType': referenceType,
      });

  static String? _text(Object? value) {
    final text = value?.toString().trim();
    return text == null || text.isEmpty ? null : text;
  }

  static String? _normalized(Object? value) => _text(value)?.toUpperCase();
}
