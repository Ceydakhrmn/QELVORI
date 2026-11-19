import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/storage/token_storage.dart';
import '../domain/app_user.dart';

class AuthRepository {
  AuthRepository(this._dio, this._tokens);

  final Dio _dio;
  final TokenStorage _tokens;

  Future<AppUser> login(String email, String password) =>
      _authenticate('/api/v1/auth/login', {'email': email, 'password': password});

  Future<AppUser> register(String name, String email, String password) =>
      _authenticate('/api/v1/auth/register', {'name': name, 'email': email, 'password': password});

  /// The signed-in user, or `null` when there is no valid session.
  Future<AppUser?> currentUser() async {
    if (await _tokens.read() == null) {
      return null;
    }
    try {
      final response = await _dio.get<Map<String, dynamic>>('/api/v1/auth/me');
      return AppUser.fromJson(response.data!);
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) {
        await _tokens.clear();
        return null;
      }
      throw ApiException.from(e);
    }
  }

  /// Changes the password. The server signs out every other device and returns new tokens for this one.
  Future<void> changePassword(String currentPassword, String newPassword) async {
    try {
      final response = await _dio.put<Map<String, dynamic>>(
        '/api/v1/auth/password',
        data: {'currentPassword': currentPassword, 'newPassword': newPassword},
      );
      await _saveTokens(response.data!);
    } on DioException catch (e) {
      throw ApiException.from(e);
    }
  }

  /// Emails a 6-digit reset code. The server answers the same whether or not the email has an account.
  Future<void> forgotPassword(String email) => _post('/api/v1/auth/forgot-password', {'email': email});

  /// Checks the code without using it up.
  Future<void> verifyResetCode(String email, String code) =>
      _post('/api/v1/auth/verify-reset-code', {'email': email, 'code': code});

  /// Sets the new password and signs this device in; every other device is signed out.
  Future<AppUser> resetPassword(String email, String code, String newPassword) =>
      _authenticate('/api/v1/auth/reset-password', {'email': email, 'code': code, 'newPassword': newPassword});

  Future<void> _post(String path, Map<String, String> body) async {
    try {
      await _dio.post<void>(path, data: body);
    } on DioException catch (e) {
      throw ApiException.from(e);
    }
  }

  /// Drops the stored session on this device only, e.g. when "Remember me" was off.
  Future<void> forgetSession() => _tokens.clear();

  Future<void> logout() async {
    final tokens = await _tokens.read();
    await _tokens.clear();
    if (tokens != null) {
      try {
        await _dio.post<void>('/api/v1/auth/logout', data: {'refreshToken': tokens.refreshToken});
      } on DioException {
        // already signed out locally; the server token simply expires
      }
    }
  }

  Future<AppUser> _authenticate(String path, Map<String, String> body) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(path, data: body);
      final data = response.data!;
      await _saveTokens(data);
      return AppUser.fromJson(data['user'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiException.from(e);
    }
  }

  Future<void> _saveTokens(Map<String, dynamic> data) => _tokens.save(
    AuthTokens(accessToken: data['accessToken'] as String, refreshToken: data['refreshToken'] as String),
  );
}

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepository(ref.watch(dioProvider), ref.watch(tokenStorageProvider)),
);
