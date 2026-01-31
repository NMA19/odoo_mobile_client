import 'dart:convert';
import 'package:flutter/foundation.dart';
import '../models/user.dart';
import '../utils/storage.dart';
import 'odoo_api.dart';

/// Authentication state provider using Provider pattern
/// Manages user session and authentication state
class AuthProvider extends ChangeNotifier {
  final OdooApiService _apiService;
  final SecureStorageService _storage = SecureStorageService();

  User? _user;
  OdooSession? _session;
  bool _isLoading = true;
  String? _error;

  // Getters
  User? get user => _user;
  OdooSession? get session => _session;
  bool get isLoading => _isLoading;
  bool get isAuthenticated => _user != null && _session?.isValid == true;
  String? get error => _error;
  OdooApiService get apiService => _apiService;

  AuthProvider(this._apiService) {
    _initializeAuth();
  }

  /// Initialize authentication state from storage
  Future<void> _initializeAuth() async {
    _isLoading = true;
    notifyListeners();

    try {
      // Try to restore session from storage
      final savedSession = await _storage.getSession();
      final savedUser = await _storage.getUser();
      final serverConfig = await _storage.getServerConfig();

      if (savedSession != null && 
          savedUser != null && 
          serverConfig != null &&
          !savedSession.isExpired) {
        
        // Configure API service
        _apiService.configure(
          serverUrl: serverConfig['server_url']!,
          database: serverConfig['database']!,
        );
        
        _apiService.setSession(
          sessionId: savedSession.sessionId,
          userId: savedSession.userId,
          cookies: savedSession.cookies,
        );

        _session = savedSession;
        _user = savedUser;
        
        // Optionally verify session is still valid
        await _verifySession();
      }
    } catch (e) {
      debugPrint('Error initializing auth: $e');
      await logout();
    }

    _isLoading = false;
    notifyListeners();
  }

  /// Verify current session is still valid
  Future<bool> _verifySession() async {
    try {
      await _apiService.getUserInfo(_user!.id);
      return true;
    } catch (e) {
      // Session invalid, clear it
      await logout();
      return false;
    }
  }

  /// Login with username and password
  Future<bool> login({
    required String serverUrl,
    required String database,
    required String username,
    required String password,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      // Configure API service
      _apiService.configure(
        serverUrl: serverUrl,
        database: database,
      );

      // Authenticate
      final result = await _apiService.authenticate(
        username: username,
        password: password,
      );

      // Create user from result
      final userInfo = result['user_info'] as Map<String, dynamic>;
      _user = User.fromJson({
        ...userInfo,
        'uid': result['user_id'],
      });

      // Create session
      _session = OdooSession(
        userId: result['user_id'] as int,
        sessionId: _apiService.sessionId ?? '',
        database: database,
        serverUrl: serverUrl,
        expiresAt: DateTime.now().add(const Duration(hours: 24)),
        cookies: result['cookies'] as Map<String, String>?,
      );

      // Save to secure storage
      await _storage.saveSession(_session!);
      await _storage.saveUser(_user!);
      await _storage.saveServerConfig(
        serverUrl: serverUrl,
        database: database,
      );

      _isLoading = false;
      notifyListeners();
      return true;
    } on OdooApiException catch (e) {
      _error = e.message;
      _isLoading = false;
      notifyListeners();
      return false;
    } catch (e) {
      _error = 'An unexpected error occurred: $e';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Logout and clear session
  Future<void> logout() async {
    _user = null;
    _session = null;
    _error = null;
    _apiService.clearSession();
    
    await _storage.clearAll();
    
    notifyListeners();
  }

  /// Clear any error messages
  void clearError() {
    _error = null;
    notifyListeners();
  }

  /// Refresh session (extend expiration)
  Future<bool> refreshSession() async {
    if (_session == null || _user == null) return false;

    try {
      // Re-authenticate to get fresh session
      final serverConfig = await _storage.getServerConfig();
      if (serverConfig == null) return false;

      // Note: In production, you'd want to implement token refresh
      // without requiring password. This is a simplified version.
      
      _session = _session!.copyWith(
        expiresAt: DateTime.now().add(const Duration(hours: 24)),
      );
      
      await _storage.saveSession(_session!);
      notifyListeners();
      return true;
    } catch (e) {
      return false;
    }
  }

  /// Update user info
  Future<void> refreshUserInfo() async {
    if (_user == null) return;

    try {
      final userInfo = await _apiService.getUserInfo(_user!.id);
      _user = User.fromJson({
        ...userInfo,
        'uid': _user!.id,
      });
      await _storage.saveUser(_user!);
      notifyListeners();
    } catch (e) {
      debugPrint('Error refreshing user info: $e');
    }
  }
}

extension OdooSessionExtension on OdooSession {
  OdooSession copyWith({
    int? userId,
    String? sessionId,
    String? database,
    String? serverUrl,
    DateTime? expiresAt,
    Map<String, String>? cookies,
  }) {
    return OdooSession(
      userId: userId ?? this.userId,
      sessionId: sessionId ?? this.sessionId,
      database: database ?? this.database,
      serverUrl: serverUrl ?? this.serverUrl,
      expiresAt: expiresAt ?? this.expiresAt,
      cookies: cookies ?? this.cookies,
    );
  }
}
