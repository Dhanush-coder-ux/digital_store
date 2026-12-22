// lib/core/auth/auth_provider.dart
//
// Full authentication state management (Direct in-app SignIn, SignUp, OTP, Reset Password, Auto-Refresh).
//

import 'dart:async';
import 'package:flutter/foundation.dart';
import 'auth_service.dart';
import 'token_storage.dart';
import '../network/api_client.dart';

enum AuthState {
  initial,
  loading,
  authenticated,
  unauthenticated,
  error,
}

class AuthProvider extends ChangeNotifier {
  final AuthService _authService;
  final TokenStorage _tokenStorage;
  ApiClient? _apiClient;

  AuthState _state = AuthState.initial;
  String? _userId;
  String? _email;
  String? _mobile;
  String? _error;

  AuthProvider({
    AuthService? authService,
    TokenStorage? tokenStorage,
  })  : _authService = authService ?? const AuthService(),
        _tokenStorage = tokenStorage ?? TokenStorage();

  AuthState get state => _state;
  String? get userId => _userId;
  String? get email => _email;
  String? get mobile => _mobile;
  String? get error => _error;
  bool get isAuthenticated => _state == AuthState.authenticated;
  bool get isLoading => _state == AuthState.loading;
  TokenStorage get tokenStorage => _tokenStorage;

  void initialize(ApiClient apiClient) {
    _apiClient = apiClient;
    _apiClient!.setTokenRefresher(_refreshAccessToken);
    _apiClient!.setSessionExpiredCallback(_handleSessionExpired);
  }

  Future<void> checkSession() async {
    _state = AuthState.loading;
    notifyListeners();

    try {
      final hasSession = await _tokenStorage.hasStoredSession();
      if (!hasSession) {
        _state = AuthState.unauthenticated;
        notifyListeners();
        return;
      }

      final isValid = await _tokenStorage.hasValidAccessToken();
      if (isValid) {
        await _loadUserInfo();
        _state = AuthState.authenticated;
        notifyListeners();
        return;
      }

      final hasRefresh = await _tokenStorage.hasRefreshToken();
      if (hasRefresh) {
        final newToken = await _refreshAccessToken();
        if (newToken != null) {
          await _loadUserInfo();
          _state = AuthState.authenticated;
          notifyListeners();
          return;
        }
      }

      await _tokenStorage.clearAll();
      _state = AuthState.unauthenticated;
      notifyListeners();
    } catch (e) {
      if (kDebugMode) print('[AuthProvider] checkSession error: $e');
      _state = AuthState.unauthenticated;
      notifyListeners();
    }
  }

  Future<Map<String, dynamic>> getPlatformConfig() =>
      _authService.getPlatformConfig(platform: 'shopiq');

  Future<Map<String, dynamic>> sendOtp({
    required String email,
    String purpose = 'SIGNIN',
  }) async {
    _error = null;
    return await _authService.sendOtp(email: email, purpose: purpose, platform: 'shopiq');
  }

  Future<bool> signInDirect({
    required String email,
    String? password,
    String? otp,
  }) async {
    _state = AuthState.loading;
    _error = null;
    notifyListeners();

    try {
      final tokens = await _authService.signIn(
        email: email,
        password: password,
        otp: otp,
        platform: 'shopiq',
      );
      await _saveAndActivateSession(tokens);
      return true;
    } catch (e) {
      _error = e.toString();
      _state = AuthState.error;
      notifyListeners();
      return false;
    }
  }

  Future<bool> signUpDirect({
    required String email,
    required String fullName,
    String? password,
    String? phone,
    String? otp,
  }) async {
    _state = AuthState.loading;
    _error = null;
    notifyListeners();

    try {
      final tokens = await _authService.signUp(
        email: email,
        fullName: fullName,
        password: password,
        phone: phone,
        otp: otp,
        platform: 'shopiq',
      );
      await _saveAndActivateSession(tokens);
      return true;
    } catch (e) {
      _error = e.toString();
      _state = AuthState.error;
      notifyListeners();
      return false;
    }
  }

  Future<Map<String, dynamic>> forgotPassword({required String email}) =>
      _authService.forgotPassword(email: email, platform: 'shopiq');

  Future<Map<String, dynamic>> resetPassword({
    required String email,
    required String otp,
    required String newPassword,
  }) =>
      _authService.resetPassword(
        email: email,
        otp: otp,
        newPassword: newPassword,
        platform: 'shopiq',
      );

  Future<void> _saveAndActivateSession(AuthTokenResponse tokens) async {
    if (tokens.accessToken.isEmpty) {
      throw const AuthException('Empty access token received');
    }
    await _tokenStorage.saveTokens(
      accessToken: tokens.accessToken,
      refreshToken: tokens.refreshToken ?? '',
      expiresIn: tokens.expiresIn,
    );
    await _loadUserInfo();
    _state = AuthState.authenticated;
    notifyListeners();
  }

  Future<String?> _refreshAccessToken() async {
    try {
      final refreshToken = await _tokenStorage.getRefreshToken();
      final version = await _tokenStorage.getTokenVersion() ?? '1';
      if (refreshToken == null || refreshToken.isEmpty) return null;

      final response = await _authService.refreshToken(
        refreshToken: refreshToken,
        version: version,
      );
      await _tokenStorage.saveAccessToken(
        response.accessToken,
        expiresIn: response.expiresIn,
      );
      return response.accessToken;
    } catch (e) {
      if (kDebugMode) print('[AuthProvider] Token refresh failed: $e');
      return null;
    }
  }

  Future<void> logout() async {
    try {
      final accessToken = await _tokenStorage.getAccessToken();
      final refreshToken = await _tokenStorage.getRefreshToken();
      if (accessToken != null) await _authService.revokeToken(accessToken);
      if (refreshToken != null) await _authService.revokeToken(refreshToken);
    } catch (_) {}

    await _tokenStorage.clearAll();
    _userId = null;
    _email = null;
    _mobile = null;
    _error = null;
    _state = AuthState.unauthenticated;
    notifyListeners();
  }

  Future<Map<String, dynamic>> requestDeleteAccountOtp() async {
    if (_userId == null && (_email == null || _email!.isEmpty)) {
      throw const AuthException('No active user logged in.');
    }
    final res = await _authService.requestDeleteAccountOtp(
      userId: _userId ?? '',
      email: _email,
    );
    if (res['user_id'] != null) {
      _userId = res['user_id'].toString();
    }
    return res;
  }

  Future<bool> verifyDeleteAccountOtp(String otp) async {
    _state = AuthState.loading;
    notifyListeners();
    try {
      await _authService.verifyDeleteAccountOtp(
        userId: _userId ?? '',
        email: _email,
        otp: otp.trim(),
      );
      await logout();
      return true;
    } catch (e) {
      _state = AuthState.authenticated;
      notifyListeners();
      rethrow;
    }
  }

  Future<bool> deleteAccount({Future<void> Function(String userId)? onServerDelete}) async {
    _state = AuthState.loading;
    notifyListeners();
    try {
      if (_userId != null && onServerDelete != null) {
        await onServerDelete(_userId!);
      }
    } catch (_) {}
    await logout();
    return true;
  }

  void _handleSessionExpired() {
    _userId = null;
    _email = null;
    _mobile = null;
    _state = AuthState.unauthenticated;
    _error = 'Session expired. Please log in again.';
    _tokenStorage.clearAll();
    notifyListeners();
  }

  Future<void> _loadUserInfo() async {
    _userId = await _tokenStorage.getUserId();
    _email = await _tokenStorage.getEmail();
    _mobile = await _tokenStorage.getMobile();
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }
}
