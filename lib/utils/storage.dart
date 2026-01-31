import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../models/user.dart';

/// Secure storage service for sensitive data
/// Uses flutter_secure_storage for encrypted storage
class SecureStorageService {
  static const _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(
      encryptedSharedPreferences: true,
    ),
    iOptions: IOSOptions(
      accessibility: KeychainAccessibility.first_unlock_this_device,
    ),
  );

  // Storage keys
  static const String _sessionKey = 'odoo_session';
  static const String _userKey = 'odoo_user';
  static const String _serverUrlKey = 'server_url';
  static const String _databaseKey = 'database';
  static const String _fcmTokenKey = 'fcm_token';

  // ============ Session Management ============

  /// Save session data securely
  Future<void> saveSession(OdooSession session) async {
    await _storage.write(
      key: _sessionKey,
      value: jsonEncode(session.toJson()),
    );
  }

  /// Get saved session
  Future<OdooSession?> getSession() async {
    final sessionJson = await _storage.read(key: _sessionKey);
    if (sessionJson == null) return null;
    
    try {
      return OdooSession.fromJson(jsonDecode(sessionJson));
    } catch (e) {
      return null;
    }
  }

  /// Clear session data
  Future<void> clearSession() async {
    await _storage.delete(key: _sessionKey);
  }

  // ============ User Management ============

  /// Save user data securely
  Future<void> saveUser(User user) async {
    await _storage.write(
      key: _userKey,
      value: jsonEncode(user.toJson()),
    );
  }

  /// Get saved user
  Future<User?> getUser() async {
    final userJson = await _storage.read(key: _userKey);
    if (userJson == null) return null;
    
    try {
      return User.fromJson(jsonDecode(userJson));
    } catch (e) {
      return null;
    }
  }

  /// Clear user data
  Future<void> clearUser() async {
    await _storage.delete(key: _userKey);
  }

  // ============ Server Configuration ============

  /// Save server configuration
  Future<void> saveServerConfig({
    required String serverUrl,
    required String database,
  }) async {
    await _storage.write(key: _serverUrlKey, value: serverUrl);
    await _storage.write(key: _databaseKey, value: database);
  }

  /// Get server configuration
  Future<Map<String, String>?> getServerConfig() async {
    final serverUrl = await _storage.read(key: _serverUrlKey);
    final database = await _storage.read(key: _databaseKey);
    
    if (serverUrl == null || database == null) return null;
    
    return {
      'server_url': serverUrl,
      'database': database,
    };
  }

  /// Clear server configuration
  Future<void> clearServerConfig() async {
    await _storage.delete(key: _serverUrlKey);
    await _storage.delete(key: _databaseKey);
  }

  // ============ FCM Token ============

  /// Save FCM token
  Future<void> saveFcmToken(String token) async {
    await _storage.write(key: _fcmTokenKey, value: token);
  }

  /// Get FCM token
  Future<String?> getFcmToken() async {
    return await _storage.read(key: _fcmTokenKey);
  }

  /// Clear FCM token
  Future<void> clearFcmToken() async {
    await _storage.delete(key: _fcmTokenKey);
  }

  // ============ Utility Methods ============

  /// Clear all stored data
  Future<void> clearAll() async {
    await _storage.deleteAll();
  }

  /// Check if user is logged in
  Future<bool> hasSession() async {
    final session = await getSession();
    return session != null && !session.isExpired;
  }

  /// Save custom key-value pair
  Future<void> saveCustom(String key, String value) async {
    await _storage.write(key: key, value: value);
  }

  /// Get custom value
  Future<String?> getCustom(String key) async {
    return await _storage.read(key: key);
  }

  /// Delete custom value
  Future<void> deleteCustom(String key) async {
    await _storage.delete(key: key);
  }
}
