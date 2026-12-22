// lib/core/auth/auth_service.dart
//
// Direct Authentication HTTP service (Email/Password, Email OTP, SignUp, Forgot/Reset Password, Refresh).
// Maps to Auth_Service routes via Gateway: /api/v1/auth/*
//

import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../services/api_config.dart';

class AuthException implements Exception {
  final String message;
  final int? statusCode;

  const AuthException(this.message, {this.statusCode});

  @override
  String toString() => message;
}

class AuthTokenResponse {
  final String accessToken;
  final String? refreshToken;
  final String tokenType;
  final int expiresIn;
  final Map<String, dynamic>? user;

  const AuthTokenResponse({
    required this.accessToken,
    this.refreshToken,
    this.tokenType = 'bearer',
    this.expiresIn = 3600,
    this.user,
  });

  factory AuthTokenResponse.fromJson(Map<String, dynamic> json) {
    return AuthTokenResponse(
      accessToken: json['access_token']?.toString() ?? '',
      refreshToken: json['refresh_token']?.toString(),
      tokenType: json['token_type']?.toString() ?? 'bearer',
      expiresIn: json['expires_in'] is int
          ? json['expires_in']
          : int.tryParse(json['expires_in']?.toString() ?? '') ?? 3600,
      user: json['user'] is Map<String, dynamic>
          ? json['user'] as Map<String, dynamic>
          : null,
    );
  }
}

class AuthService {
  static const _timeout = Duration(seconds: 20);
  static const _headers = {
    'Content-Type': 'application/json',
    'Accept': 'application/json',
  };

  const AuthService();

  Future<Map<String, dynamic>> getPlatformConfig({String platform = 'shopiq'}) async {
    try {
      final response = await http
          .get(Uri.parse(ApiConfig.authPlatformConfig(platform)), headers: _headers)
          .timeout(_timeout);
      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic>) return decoded;
      }
    } catch (_) {}
    return {
      'platform': platform,
      'allow_signup': true,
      'allow_signin': true,
      'allow_forgot_password': true,
      'require_signup_otp': true,
    };
  }

  Future<Map<String, dynamic>> sendOtp({
    required String email,
    String purpose = 'SIGNIN',
    String platform = 'shopiq',
  }) async {
    final response = await http
        .post(
          Uri.parse(ApiConfig.authSendOtp),
          headers: _headers,
          body: jsonEncode({
            'platform': platform,
            'email': email.trim().toLowerCase(),
            'purpose': purpose,
          }),
        )
        .timeout(_timeout);

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final body = jsonDecode(response.body);
      return body is Map<String, dynamic> ? body : {'sent': true};
    }
    throw AuthException(
      _extractDetail(response.body) ?? 'Failed to send verification code.',
      statusCode: response.statusCode,
    );
  }

  Future<AuthTokenResponse> signIn({
    required String email,
    String? password,
    String? otp,
    String platform = 'shopiq',
  }) async {
    final payload = <String, dynamic>{
      'platform': platform,
      'email': email.trim().toLowerCase(),
      if (password != null && password.isNotEmpty) 'password': password,
      if (otp != null && otp.isNotEmpty) 'otp': otp.trim(),
    };

    final response = await http
        .post(
          Uri.parse(ApiConfig.authSignIn),
          headers: _headers,
          body: jsonEncode(payload),
        )
        .timeout(_timeout);

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final body = jsonDecode(response.body);
      if (body is Map<String, dynamic> && body['access_token'] != null) {
        return AuthTokenResponse.fromJson(body);
      }
      throw const AuthException('Invalid sign-in response from server.');
    }
    throw AuthException(
      _extractDetail(response.body) ?? 'Sign in failed (${response.statusCode}).',
      statusCode: response.statusCode,
    );
  }

  Future<AuthTokenResponse> signUp({
    required String email,
    required String fullName,
    String? password,
    String? phone,
    String? otp,
    String platform = 'shopiq',
  }) async {
    final payload = <String, dynamic>{
      'platform': platform,
      'email': email.trim().toLowerCase(),
      'full_name': fullName.trim(),
      'role': 'USER',
      if (password != null && password.isNotEmpty) 'password': password,
      if (phone != null && phone.trim().isNotEmpty) 'phone': phone.trim(),
      if (otp != null && otp.trim().isNotEmpty) 'otp': otp.trim(),
    };

    final response = await http
        .post(
          Uri.parse(ApiConfig.authSignUp),
          headers: _headers,
          body: jsonEncode(payload),
        )
        .timeout(_timeout);

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final body = jsonDecode(response.body);
      if (body is Map<String, dynamic> && body['access_token'] != null) {
        return AuthTokenResponse.fromJson(body);
      }
      throw const AuthException('Invalid sign-up response from server.');
    }
    throw AuthException(
      _extractDetail(response.body) ?? 'Sign up failed (${response.statusCode}).',
      statusCode: response.statusCode,
    );
  }

  Future<Map<String, dynamic>> forgotPassword({
    required String email,
    String platform = 'shopiq',
  }) async {
    final response = await http
        .post(
          Uri.parse(ApiConfig.authForgotPassword),
          headers: _headers,
          body: jsonEncode({
            'platform': platform,
            'email': email.trim().toLowerCase(),
          }),
        )
        .timeout(_timeout);

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final body = jsonDecode(response.body);
      return body is Map<String, dynamic> ? body : {'sent': true};
    }
    throw AuthException(
      _extractDetail(response.body) ?? 'Failed to send password reset code.',
      statusCode: response.statusCode,
    );
  }

  Future<Map<String, dynamic>> resetPassword({
    required String email,
    required String otp,
    required String newPassword,
    String platform = 'shopiq',
  }) async {
    final response = await http
        .post(
          Uri.parse(ApiConfig.authResetPassword),
          headers: _headers,
          body: jsonEncode({
            'platform': platform,
            'email': email.trim().toLowerCase(),
            'otp': otp.trim(),
            'new_password': newPassword,
          }),
        )
        .timeout(_timeout);

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final body = jsonDecode(response.body);
      return body is Map<String, dynamic> ? body : {'reset': true};
    }
    throw AuthException(
      _extractDetail(response.body) ?? 'Password reset failed.',
      statusCode: response.statusCode,
    );
  }

  Future<AuthTokenResponse> refreshToken({
    required String refreshToken,
    String version = '1',
  }) async {
    final response = await http
        .post(
          Uri.parse(ApiConfig.authRefresh),
          headers: _headers,
          body: jsonEncode({
            'refresh_token': refreshToken,
            'version': version,
          }),
        )
        .timeout(_timeout);

    if (response.statusCode == 200) {
      final body = jsonDecode(response.body);
      return AuthTokenResponse.fromJson(body as Map<String, dynamic>);
    } else {
      final detail = _extractDetail(response.body);
      throw Exception(detail ?? 'Token refresh failed (${response.statusCode})');
    }
  }

  Future<void> revokeToken(String token) async {
    try {
      await http
          .post(
            Uri.parse(ApiConfig.authRevoke),
            headers: _headers,
            body: jsonEncode({'token': token}),
          )
          .timeout(_timeout);
    } catch (_) {}
  }

  Future<Map<String, dynamic>> requestDeleteAccountOtp({
    required String userId,
    String? email,
  }) async {
    final response = await http
        .post(
          Uri.parse(ApiConfig.authDeleteAccountRequestOtp),
          headers: _headers,
          body: jsonEncode({
            'user_id': userId,
            if (email != null && email.isNotEmpty) 'email': email,
            'scope': 'shopiq',
          }),
        )
        .timeout(_timeout);

    final data = jsonDecode(response.body);
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return data is Map<String, dynamic> ? data : {'success': true};
    }
    throw AuthException(
      _extractDetail(response.body) ?? 'Failed to send verification code.',
      statusCode: response.statusCode,
    );
  }

  Future<Map<String, dynamic>> verifyDeleteAccountOtp({
    required String userId,
    String? email,
    required String otp,
  }) async {
    final response = await http
        .post(
          Uri.parse(ApiConfig.authDeleteAccountVerifyOtp),
          headers: _headers,
          body: jsonEncode({
            if (userId.isNotEmpty) 'user_id': userId,
            if (email != null && email.isNotEmpty) 'email': email,
            'otp': otp,
            'scope': 'shopiq',
          }),
        )
        .timeout(_timeout);

    final data = jsonDecode(response.body);
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return data is Map<String, dynamic> ? data : {'success': true};
    }
    throw AuthException(
      _extractDetail(response.body) ?? 'Invalid verification code.',
      statusCode: response.statusCode,
    );
  }

  String? _extractDetail(String body) {
    try {
      final json = jsonDecode(body);
      if (json is Map) {
        final uiMsg = json['ui_msg']?.toString();
        if (uiMsg != null && uiMsg.isNotEmpty) return uiMsg;
        final detail = json['detail'];
        if (detail is String && detail.isNotEmpty) return detail;
        if (detail is Map) return detail['msg']?.toString();
      }
    } catch (_) {}
    return null;
  }
}
