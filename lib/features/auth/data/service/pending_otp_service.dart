import 'dart:convert';

import 'package:opassage/core/storage/secure_storage_service.dart';
import 'package:opassage/features/auth/domain/models/registration_draft.dart';

class PendingOtpService {
  static const _fallbackValidity = Duration(minutes: 10);
  static const _resendCooldown = Duration(seconds: 60);
  static const _maximumRetention = Duration(hours: 24);

  final SecureStorageService _storage;

  PendingOtpService(this._storage);

  Future<RegistrationDraft> rememberChallenge(
    RegistrationDraft draft,
  ) async {
    final now = DateTime.now().toUtc();
    final resumable = draft.copyWith(
      expiresAt: draft.expiresAt ?? now.add(_fallbackValidity),
      resendAvailableAt: now.add(_resendCooldown),
    );
    await _write(resumable, now);
    return resumable;
  }

  Future<RegistrationDraft> rememberVerified(
    RegistrationDraft draft,
  ) async {
    final now = DateTime.now().toUtc();
    await _write(draft, now);
    return draft;
  }

  Future<RegistrationDraft?> restore() async {
    final payload = await _storage.getPendingOtpFlow();
    if (payload == null || payload.isEmpty) return null;
    try {
      final json = jsonDecode(payload) as Map<String, dynamic>;
      final savedAt = DateTime.parse(json['savedAt'] as String).toUtc();
      if (DateTime.now().toUtc().difference(savedAt) > _maximumRetention) {
        await clear();
        return null;
      }
      final draft = RegistrationDraft.fromJson(
        json['draft'] as Map<String, dynamic>,
      );
      if (draft.channel.isEmpty ||
          draft.destination.isEmpty ||
          draft.challengeId?.isNotEmpty != true) {
        await clear();
        return null;
      }
      if (draft.isVerified &&
          draft.expiresAt != null &&
          !draft.expiresAt!.isAfter(DateTime.now().toUtc())) {
        await clear();
        return null;
      }
      return draft;
    } catch (_) {
      await clear();
      return null;
    }
  }

  Future<void> clear() => _storage.clearPendingOtpFlow();

  Future<void> _write(RegistrationDraft draft, DateTime savedAt) {
    return _storage.savePendingOtpFlow(
      jsonEncode({
        'savedAt': savedAt.toIso8601String(),
        'draft': draft.toJson(),
      }),
    );
  }
}
