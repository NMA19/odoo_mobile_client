import 'dart:convert';
import 'package:hive/hive.dart';

/// Service for caching API data locally
/// Enables offline support and reduces API calls
class CacheService {
  static const String _cacheBoxName = 'cache';
  static const Duration _defaultExpiration = Duration(hours: 1);

  Box? _cacheBox;

  Future<Box> get _box async {
    _cacheBox ??= await Hive.openBox(_cacheBoxName);
    return _cacheBox!;
  }

  /// Save data to cache with optional expiration
  Future<void> put<T>({
    required String key,
    required T data,
    Duration? expiration,
  }) async {
    final box = await _box;
    final expirationTime = DateTime.now()
        .add(expiration ?? _defaultExpiration)
        .millisecondsSinceEpoch;

    final cacheEntry = {
      'data': data is String ? data : jsonEncode(data),
      'expiration': expirationTime,
      'timestamp': DateTime.now().millisecondsSinceEpoch,
    };

    await box.put(key, cacheEntry);
  }

  /// Get data from cache if not expired
  Future<T?> get<T>({
    required String key,
    T Function(dynamic)? decoder,
  }) async {
    final box = await _box;
    final cacheEntry = box.get(key);

    if (cacheEntry == null) return null;

    final expiration = cacheEntry['expiration'] as int?;
    if (expiration != null && DateTime.now().millisecondsSinceEpoch > expiration) {
      // Cache expired, remove it
      await box.delete(key);
      return null;
    }

    final data = cacheEntry['data'];
    
    if (decoder != null) {
      try {
        final decoded = data is String ? jsonDecode(data) : data;
        return decoder(decoded);
      } catch (e) {
        return null;
      }
    }

    return data as T?;
  }

  /// Get cached data or fetch from API
  Future<T> getOrFetch<T>({
    required String key,
    required Future<T> Function() fetcher,
    T Function(dynamic)? decoder,
    Duration? expiration,
  }) async {
    // Try to get from cache first
    final cached = await get<T>(key: key, decoder: decoder);
    if (cached != null) {
      return cached;
    }

    // Fetch fresh data
    final freshData = await fetcher();
    
    // Cache it
    await put(key: key, data: freshData, expiration: expiration);
    
    return freshData;
  }

  /// Check if cache entry exists and is valid
  Future<bool> hasValid(String key) async {
    final box = await _box;
    final cacheEntry = box.get(key);

    if (cacheEntry == null) return false;

    final expiration = cacheEntry['expiration'] as int?;
    return expiration == null || 
           DateTime.now().millisecondsSinceEpoch <= expiration;
  }

  /// Remove specific cache entry
  Future<void> remove(String key) async {
    final box = await _box;
    await box.delete(key);
  }

  /// Clear all cache entries
  Future<void> clearAll() async {
    final box = await _box;
    await box.clear();
  }

  /// Clear expired entries only
  Future<void> clearExpired() async {
    final box = await _box;
    final now = DateTime.now().millisecondsSinceEpoch;
    
    final keysToRemove = <dynamic>[];
    
    for (final key in box.keys) {
      final entry = box.get(key);
      if (entry != null) {
        final expiration = entry['expiration'] as int?;
        if (expiration != null && now > expiration) {
          keysToRemove.add(key);
        }
      }
    }

    for (final key in keysToRemove) {
      await box.delete(key);
    }
  }

  /// Get cache statistics
  Future<Map<String, dynamic>> getStats() async {
    final box = await _box;
    final now = DateTime.now().millisecondsSinceEpoch;
    
    int validCount = 0;
    int expiredCount = 0;
    
    for (final key in box.keys) {
      final entry = box.get(key);
      if (entry != null) {
        final expiration = entry['expiration'] as int?;
        if (expiration == null || now <= expiration) {
          validCount++;
        } else {
          expiredCount++;
        }
      }
    }

    return {
      'total_entries': box.length,
      'valid_entries': validCount,
      'expired_entries': expiredCount,
    };
  }
}

// Cache keys constants for easy management
class CacheKeys {
  static const String dashboardStats = 'dashboard_stats';
  static const String recentOrders = 'recent_orders';
  static const String activities = 'activities';
  static const String userInfo = 'user_info';
  static const String products = 'products';
  static const String customers = 'customers';
  
  static String orderDetail(int id) => 'order_$id';
  static String productDetail(int id) => 'product_$id';
  static String customerDetail(int id) => 'customer_$id';
}
