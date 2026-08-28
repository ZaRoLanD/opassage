import 'package:dio/dio.dart';
import 'package:opassage/features/auth/data/dto/auth_response_dto.dart';
import 'package:opassage/features/auth/domain/models/verification_status.dart';
import 'package:opassage/features/auth/domain/models/registration_draft.dart';
import 'package:opassage/features/auth/domain/models/password_reset_challenge.dart';
import 'package:opassage/shared/models/api_response.dart';
import 'package:opassage/shared/models/user.dart';
import 'package:opassage/shared/utils/role_mapper.dart';

class AuthRemoteDatasource {
  final Dio _dio;

  AuthRemoteDatasource(this._dio);

  Future<ApiResponse<AuthResponseDto>> login({
    required String identifier,
    required String password,
    String? verificationToken,
    Duration? receiveTimeout,
  }) async {
    final response = await _dio.post(
      '/auth/login',
      options: receiveTimeout == null
          ? null
          : Options(receiveTimeout: receiveTimeout),
      data: {
        'identifier': identifier,
        'password': password,
        if (verificationToken?.isNotEmpty == true)
          'verificationToken': verificationToken,
      },
    );

    return ApiResponse.fromJson(
      response.data as Map<String, dynamic>,
      (json) => AuthResponseDto.fromJson(json as Map<String, dynamic>),
    );
  }

  Future<ApiResponse<AuthResponseDto>> loginWithGoogle({
    required String firebaseIdToken,
  }) async {
    final response = await _dio.post(
      '/auth/google',
      data: {'firebaseIdToken': firebaseIdToken},
    );

    return ApiResponse.fromJson(
      response.data as Map<String, dynamic>,
      (json) => AuthResponseDto.fromJson(json as Map<String, dynamic>),
    );
  }

  Future<ApiResponse<AuthResponseDto>> loginWithFacebook({
    required String firebaseIdToken,
  }) async {
    final response = await _dio.post(
      '/auth/facebook',
      data: {'firebaseIdToken': firebaseIdToken},
    );

    return ApiResponse.fromJson(
      response.data as Map<String, dynamic>,
      (json) => AuthResponseDto.fromJson(json as Map<String, dynamic>),
    );
  }

  /// GET /auth/me — retourne AuthResponseDto (même structure que login)
  /// On en extrait uniquement le User

  Future<ApiResponse<AuthResponseDto>> register({
    required String pseudonym,
    String? email,
    String? phoneNumber,
    required String password,
    required String role,
    String? referralCode,
    required String verificationToken,
  }) async {
    final response = await _dio.post(
      '/auth/register',
      options: Options(receiveTimeout: const Duration(seconds: 150)),
      data: {
        'pseudonym': pseudonym,
        if (email != null && email.trim().isNotEmpty) 'email': email.trim(),
        if (phoneNumber != null && phoneNumber.trim().isNotEmpty)
          'phoneNumber': phoneNumber.trim(),
        'password': password,
        'role': role,
        'verificationToken': verificationToken,
        if (referralCode != null && referralCode.trim().isNotEmpty)
          'referralCode': referralCode.trim(),
      },
    );

    return ApiResponse.fromJson(
      response.data as Map<String, dynamic>,
      (json) => AuthResponseDto.fromJson(json as Map<String, dynamic>),
    );
  }

  Future<RegistrationDraft> startRegistrationVerification({
    String? email,
    String? phoneNumber,
  }) async {
    final response = await _dio.post(
      '/auth/registration/verification/send',
      data: {
        if (email?.trim().isNotEmpty == true) 'email': email!.trim(),
        if (phoneNumber?.trim().isNotEmpty == true)
          'phoneNumber': phoneNumber!.trim(),
      },
    );
    return _registrationDraftFromResponse(response.data);
  }

  Future<RegistrationDraft> verifyRegistrationOtp({
    required String challengeId,
    required String code,
  }) async {
    final response = await _dio.post(
      '/auth/registration/verification/verify',
      data: {'challengeId': challengeId, 'code': code},
    );
    return _registrationDraftFromResponse(response.data);
  }

  Future<RegistrationDraft> verifyGoogleRegistration({
    required String firebaseIdToken,
  }) async {
    final response = await _dio.post(
      '/auth/registration/google/verify',
      data: {'firebaseIdToken': firebaseIdToken},
    );
    return _registrationDraftFromResponse(response.data);
  }

  RegistrationDraft _registrationDraftFromResponse(dynamic rawResponse) {
    final response = rawResponse as Map<String, dynamic>;
    final data = response['data'] as Map<String, dynamic>?;
    if (response['success'] != true || data == null) {
      throw Exception(
        response['message']?.toString() ?? 'Vérification impossible',
      );
    }
    return RegistrationDraft.fromJson(data);
  }

  Future<User> getCurrentUser({Duration? receiveTimeout}) async {
    final response = await _dio.get(
      '/auth/me',
      options: receiveTimeout == null
          ? null
          : Options(receiveTimeout: receiveTimeout),
    );

    final apiResponse = ApiResponse<AuthResponseDto>.fromJson(
      response.data as Map<String, dynamic>,
      (json) => AuthResponseDto.fromJson(json as Map<String, dynamic>),
    );

    if (!apiResponse.success || apiResponse.data == null) {
      throw Exception('GET /auth/me : ${apiResponse.message}');
    }

    final dto = apiResponse.data!;

    return User(
      id: dto.userId,
      email: dto.email,
      firstName: dto.firstName,
      lastName: dto.lastName,
      phoneNumber: dto.phoneNumber,
      profilePhotoUrl: dto.profilePhotoUrl,
      isVerified: dto.isVerified,
      emailVerified: dto.emailVerified,
      phoneVerified: dto.phoneVerified,
      roles: RoleMapper.fromList(dto.roles),
    );
  }

  Future<VerificationStatus> getVerificationStatus() async {
    final response = await _dio.get('/auth/verification/status');
    final apiResponse = ApiResponse<VerificationStatus>.fromJson(
      response.data as Map<String, dynamic>,
      (json) => VerificationStatus.fromJson(json as Map<String, dynamic>),
    );
    if (!apiResponse.success || apiResponse.data == null) {
      throw Exception(
          apiResponse.message ?? 'Statut de vérification indisponible');
    }
    return apiResponse.data!;
  }

  Future<String> createFirebaseSession({String? firebaseIdToken}) async {
    final response = await _dio.post(
      '/auth/firebase/session',
      data: {
        if (firebaseIdToken != null && firebaseIdToken.isNotEmpty)
          'firebaseIdToken': firebaseIdToken,
      },
    );
    final data = response.data as Map<String, dynamic>;
    final payload = data['data'] as Map<String, dynamic>?;
    final customToken = payload?['customToken']?.toString();
    if (data['success'] != true || customToken == null || customToken.isEmpty) {
      throw Exception(
        data['message']?.toString() ?? 'Session temporairement indisponible',
      );
    }
    return customToken;
  }

  Future<VerificationStatus> sendVerificationEmail() async {
    final response = await _dio.post('/auth/verification/email/send');
    final apiResponse = ApiResponse<VerificationStatus>.fromJson(
      response.data as Map<String, dynamic>,
      (json) => VerificationStatus.fromJson(json as Map<String, dynamic>),
    );
    if (!apiResponse.success || apiResponse.data == null) {
      throw Exception(
        apiResponse.message ?? 'Envoi de l\'email de vérification impossible',
      );
    }
    return apiResponse.data!;
  }

  Future<VerificationStatus> sendSmsOtp() async {
    final response = await _dio.post('/auth/verification/sms/send');
    final apiResponse = ApiResponse<VerificationStatus>.fromJson(
      response.data as Map<String, dynamic>,
      (json) => VerificationStatus.fromJson(json as Map<String, dynamic>),
    );
    if (!apiResponse.success || apiResponse.data == null) {
      throw Exception(
        apiResponse.message ?? 'Envoi du code SMS impossible',
      );
    }
    return apiResponse.data!;
  }

  Future<VerificationStatus> verifySmsOtp(String code) async {
    final response = await _dio.post(
      '/auth/verification/sms/verify',
      data: {'code': code},
    );
    final apiResponse = ApiResponse<VerificationStatus>.fromJson(
      response.data as Map<String, dynamic>,
      (json) => VerificationStatus.fromJson(json as Map<String, dynamic>),
    );
    if (!apiResponse.success || apiResponse.data == null) {
      throw Exception(apiResponse.message ?? 'Code SMS invalide');
    }
    return apiResponse.data!;
  }

  Future<VerificationStatus> confirmFirebaseEmail({
    required String firebaseIdToken,
  }) async {
    final response = await _dio.post(
      '/auth/verification/email/firebase',
      data: {
        'firebaseEmailVerified': true,
        'firebaseIdToken': firebaseIdToken,
      },
    );
    final apiResponse = ApiResponse<VerificationStatus>.fromJson(
      response.data as Map<String, dynamic>,
      (json) => VerificationStatus.fromJson(json as Map<String, dynamic>),
    );
    if (!apiResponse.success || apiResponse.data == null) {
      throw Exception(apiResponse.message ?? 'Vérification email impossible');
    }
    return apiResponse.data!;
  }

  Future<VerificationStatus> confirmFirebasePhone({
    required String firebaseIdToken,
  }) async {
    final response = await _dio.post(
      '/auth/verification/phone/firebase',
      data: {'firebaseIdToken': firebaseIdToken},
    );
    final apiResponse = ApiResponse<VerificationStatus>.fromJson(
      response.data as Map<String, dynamic>,
      (json) => VerificationStatus.fromJson(json as Map<String, dynamic>),
    );
    if (!apiResponse.success || apiResponse.data == null) {
      throw Exception(
          apiResponse.message ?? 'Verification telephone impossible');
    }
    return apiResponse.data!;
  }

  Future<String> uploadProfilePhoto(String filePath) async {
    final response = await _dio.post(
      '/users/me/profile-photo',
      data: FormData.fromMap({
        'photo': await MultipartFile.fromFile(filePath),
      }),
      options: Options(contentType: 'multipart/form-data'),
    );

    final apiResponse = ApiResponse<Map<String, dynamic>>.fromJson(
      response.data as Map<String, dynamic>,
      (json) => json as Map<String, dynamic>,
    );

    if (!apiResponse.success || apiResponse.data == null) {
      throw Exception(apiResponse.message ?? 'Upload photo indisponible');
    }

    return apiResponse.data!['profilePhotoUrl']?.toString() ?? '';
  }

  Future<ApiResponse<AuthResponseDto>> refresh({
    required String refreshToken,
  }) async {
    final response = await _dio.post(
      '/auth/refresh',
      data: {'refreshToken': refreshToken},
    );

    return ApiResponse.fromJson(
      response.data as Map<String, dynamic>,
      (json) => AuthResponseDto.fromJson(json as Map<String, dynamic>),
    );
  }

  Future<void> logout({required String refreshToken}) async {
    await _dio.post(
      '/auth/logout',
      data: {'refreshToken': refreshToken},
    );
  }

  Future<RegistrationDraft> startLoginVerification({
    String? email,
    String? phoneNumber,
  }) async {
    final response = await _dio.post(
      '/auth/login/verification/send',
      data: {
        if (email?.trim().isNotEmpty == true) 'email': email!.trim(),
        if (phoneNumber?.trim().isNotEmpty == true)
          'phoneNumber': phoneNumber!.trim(),
      },
    );
    return _registrationDraftFromResponse(response.data);
  }

  Future<RegistrationDraft> verifyLoginOtp({
    required String challengeId,
    required String code,
  }) async {
    final response = await _dio.post(
      '/auth/login/verification/verify',
      data: {'challengeId': challengeId, 'code': code},
    );
    return _registrationDraftFromResponse(response.data);
  }

  Future<void> unlockApplication(String password) async {
    final response = await _dio.post(
      '/auth/unlock',
      data: {'password': password},
    );
    final data = response.data as Map<String, dynamic>;
    if (data['success'] != true) {
      throw Exception(
          data['message']?.toString() ?? 'Déverrouillage impossible');
    }
  }

  Future<void> updateProfile({
    required String fullName,
    String? phoneNumber,
    String? email,
  }) async {
    final response = await _dio.put(
      '/users/me',
      data: {
        'fullName': fullName,
        if (phoneNumber != null && phoneNumber.isNotEmpty)
          'phoneNumber': phoneNumber,
        if (email != null && email.isNotEmpty) 'email': email,
      },
    );

    final data = response.data as Map<String, dynamic>;
    if (data['success'] != true) {
      throw Exception(data['message']?.toString() ?? 'Mise à jour impossible');
    }
  }

  Future<void> changePassword({
    required String oldPassword,
    required String newPassword,
  }) async {
    final response = await _dio.put(
      '/users/me/password',
      data: {
        'oldPassword': oldPassword,
        'newPassword': newPassword,
      },
    );

    final data = response.data as Map<String, dynamic>;
    if (data['success'] != true) {
      throw Exception(data['message']?.toString() ?? 'Changement impossible');
    }
  }

  Future<PasswordResetChallenge> requestPasswordReset({
    required String identifier,
    required String channel,
  }) async {
    final response = await _dio.post(
      '/auth/forgot-password',
      data: {
        'identifier': identifier,
        'channel': channel,
      },
    );

    final data = response.data as Map<String, dynamic>;
    final payload = data['data'] as Map<String, dynamic>?;
    if (data['success'] != true || payload == null) {
      throw Exception(data['message']?.toString() ?? 'Demande impossible');
    }
    return PasswordResetChallenge.fromJson(payload);
  }

  Future<PasswordResetChallenge> verifyPasswordResetCode({
    required String challengeId,
    required String code,
  }) async {
    final response = await _dio.post(
      '/auth/forgot-password/verify',
      data: {'challengeId': challengeId, 'code': code},
    );
    final data = response.data as Map<String, dynamic>;
    final payload = data['data'] as Map<String, dynamic>?;
    if (data['success'] != true || payload == null) {
      throw Exception(data['message']?.toString() ?? 'Code invalide');
    }
    return PasswordResetChallenge.fromJson(payload);
  }

  Future<void> resetPassword({
    required String resetToken,
    required String newPassword,
  }) async {
    final response = await _dio.post(
      '/auth/reset-password',
      data: {
        'resetToken': resetToken,
        'newPassword': newPassword,
      },
    );

    final data = response.data as Map<String, dynamic>;
    if (data['success'] != true) {
      throw Exception(
          data['message']?.toString() ?? 'Réinitialisation impossible');
    }
  }
}
