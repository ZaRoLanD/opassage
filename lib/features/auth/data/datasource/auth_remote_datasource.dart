import 'package:dio/dio.dart';
import 'package:opassage/features/auth/data/dto/auth_response_dto.dart';
import 'package:opassage/shared/models/api_response.dart';
import 'package:opassage/shared/models/user.dart';
import 'package:opassage/shared/utils/role_mapper.dart';

class AuthRemoteDatasource {
  final Dio _dio;

  AuthRemoteDatasource(this._dio);

  Future<ApiResponse<AuthResponseDto>> login({
    required String identifier,
    required String password,
  }) async {
    final response = await _dio.post(
      '/auth/login',
      data: {
        'identifier': identifier,
        'password': password,
      },
    );

    return ApiResponse.fromJson(
      response.data as Map<String, dynamic>,
      (json) => AuthResponseDto.fromJson(json as Map<String, dynamic>),
    );
  }

  /// GET /auth/me — retourne AuthResponseDto (même structure que login)
  /// On en extrait uniquement le User
  Future<User> getCurrentUser() async {
    final response = await _dio.get('/auth/me');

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
      isVerified: dto.isVerified,
      roles: RoleMapper.fromList(dto.roles),
    );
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

  Future<void> logout() async {
    await _dio.post('/auth/logout');
  }
  }
