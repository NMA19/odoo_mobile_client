import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/user.dart';

/// Odoo JSON-RPC API Service
/// Handles all communication with the Odoo backend
class OdooApiService {
  String? _serverUrl;
  String? _database;
  String? _sessionId;
  int? _userId;
  Map<String, String>? _cookies;

  // Getters
  String? get serverUrl => _serverUrl;
  String? get database => _database;
  String? get sessionId => _sessionId;
  int? get userId => _userId;
  Map<String, String>? get cookies => _cookies;
  bool get isConfigured => _serverUrl != null && _database != null;

  /// Configure the API service with server details
  void configure({
    required String serverUrl,
    required String database,
  }) {
    _serverUrl = serverUrl.endsWith('/') 
        ? serverUrl.substring(0, serverUrl.length - 1) 
        : serverUrl;
    _database = database;
  }

  /// Set session data after successful authentication
  void setSession({
    required String sessionId,
    required int userId,
    Map<String, String>? cookies,
  }) {
    _sessionId = sessionId;
    _userId = userId;
    _cookies = cookies;
  }

  /// Clear session data on logout
  void clearSession() {
    _sessionId = null;
    _userId = null;
    _cookies = null;
  }

  /// Get HTTP headers for API requests
  Map<String, String> get _headers {
    final headers = <String, String>{
      'Content-Type': 'application/json',
    };
    
    if (_cookies != null && _cookies!.isNotEmpty) {
      headers['Cookie'] = _cookies!.entries
          .map((e) => '${e.key}=${e.value}')
          .join('; ');
    }
    
    return headers;
  }

  /// Authenticate user with Odoo
  /// Returns user ID on success, throws exception on failure
  Future<Map<String, dynamic>> authenticate({
    required String username,
    required String password,
  }) async {
    if (!isConfigured) {
      throw OdooApiException('API not configured. Call configure() first.');
    }

    final response = await _jsonRpcCall(
      endpoint: '/jsonrpc',
      service: 'common',
      method: 'authenticate',
      args: [_database, username, password, {}],
    );

    if (response['result'] == null || response['result'] == false) {
      throw OdooApiException('Invalid credentials');
    }

    final userId = response['result'] as int;
    _userId = userId;

    // Extract session cookies from response
    final setCookieHeader = response['headers']?['set-cookie'];
    if (setCookieHeader != null) {
      _parseCookies(setCookieHeader);
    }

    // Fetch user details
    final userInfo = await getUserInfo(userId);
    
    return {
      'user_id': userId,
      'user_info': userInfo,
      'cookies': _cookies,
    };
  }

  /// Get version information from Odoo server
  Future<Map<String, dynamic>> getServerVersion() async {
    if (_serverUrl == null) {
      throw OdooApiException('Server URL not configured');
    }

    final response = await _jsonRpcCall(
      endpoint: '/jsonrpc',
      service: 'common',
      method: 'version',
      args: [],
    );

    return response['result'] ?? {};
  }

  /// Get list of available databases
  Future<List<String>> getDatabases() async {
    if (_serverUrl == null) {
      throw OdooApiException('Server URL not configured');
    }

    try {
      final response = await _jsonRpcCall(
        endpoint: '/jsonrpc',
        service: 'db',
        method: 'list',
        args: [],
      );

      return List<String>.from(response['result'] ?? []);
    } catch (e) {
      // Some Odoo configurations don't allow listing databases
      return [];
    }
  }

  /// Get user information
  Future<Map<String, dynamic>> getUserInfo(int userId) async {
    final result = await searchRead(
      model: 'res.users',
      domain: [['id', '=', userId]],
      fields: [
        'name', 'login', 'email', 'image_128', 
        'partner_id', 'company_id', 'company_ids', 
        'lang', 'tz'
      ],
      limit: 1,
    );

    if (result.isEmpty) {
      throw OdooApiException('User not found');
    }

    return result.first;
  }

  /// Search and read records from Odoo model
  Future<List<Map<String, dynamic>>> searchRead({
    required String model,
    List<dynamic>? domain,
    List<String>? fields,
    int? limit,
    int? offset,
    String? order,
  }) async {
    if (!isConfigured || _userId == null) {
      throw OdooApiException('Not authenticated');
    }

    final kwargs = <String, dynamic>{};
    if (fields != null) kwargs['fields'] = fields;
    if (limit != null) kwargs['limit'] = limit;
    if (offset != null) kwargs['offset'] = offset;
    if (order != null) kwargs['order'] = order;

    final response = await _jsonRpcCall(
      endpoint: '/jsonrpc',
      service: 'object',
      method: 'execute_kw',
      args: [
        _database,
        _userId,
        _sessionId ?? '',
        model,
        'search_read',
        [domain ?? []],
        kwargs,
      ],
    );

    return List<Map<String, dynamic>>.from(response['result'] ?? []);
  }

  /// Read specific records by IDs
  Future<List<Map<String, dynamic>>> read({
    required String model,
    required List<int> ids,
    List<String>? fields,
  }) async {
    if (!isConfigured || _userId == null) {
      throw OdooApiException('Not authenticated');
    }

    final response = await _jsonRpcCall(
      endpoint: '/jsonrpc',
      service: 'object',
      method: 'execute_kw',
      args: [
        _database,
        _userId,
        _sessionId ?? '',
        model,
        'read',
        [ids],
        {'fields': fields ?? []},
      ],
    );

    return List<Map<String, dynamic>>.from(response['result'] ?? []);
  }

  /// Create a new record
  Future<int> create({
    required String model,
    required Map<String, dynamic> values,
  }) async {
    if (!isConfigured || _userId == null) {
      throw OdooApiException('Not authenticated');
    }

    final response = await _jsonRpcCall(
      endpoint: '/jsonrpc',
      service: 'object',
      method: 'execute_kw',
      args: [
        _database,
        _userId,
        _sessionId ?? '',
        model,
        'create',
        [values],
      ],
    );

    return response['result'] as int;
  }

  /// Update existing records
  Future<bool> write({
    required String model,
    required List<int> ids,
    required Map<String, dynamic> values,
  }) async {
    if (!isConfigured || _userId == null) {
      throw OdooApiException('Not authenticated');
    }

    final response = await _jsonRpcCall(
      endpoint: '/jsonrpc',
      service: 'object',
      method: 'execute_kw',
      args: [
        _database,
        _userId,
        _sessionId ?? '',
        model,
        'write',
        [ids, values],
      ],
    );

    return response['result'] == true;
  }

  /// Delete records
  Future<bool> unlink({
    required String model,
    required List<int> ids,
  }) async {
    if (!isConfigured || _userId == null) {
      throw OdooApiException('Not authenticated');
    }

    final response = await _jsonRpcCall(
      endpoint: '/jsonrpc',
      service: 'object',
      method: 'execute_kw',
      args: [
        _database,
        _userId,
        _sessionId ?? '',
        model,
        'unlink',
        [ids],
      ],
    );

    return response['result'] == true;
  }

  /// Call any method on an Odoo model
  Future<dynamic> callMethod({
    required String model,
    required String method,
    List<dynamic>? args,
    Map<String, dynamic>? kwargs,
  }) async {
    if (!isConfigured || _userId == null) {
      throw OdooApiException('Not authenticated');
    }

    final response = await _jsonRpcCall(
      endpoint: '/jsonrpc',
      service: 'object',
      method: 'execute_kw',
      args: [
        _database,
        _userId,
        _sessionId ?? '',
        model,
        method,
        args ?? [],
        kwargs ?? {},
      ],
    );

    return response['result'];
  }

  /// Get count of records
  Future<int> searchCount({
    required String model,
    List<dynamic>? domain,
  }) async {
    if (!isConfigured || _userId == null) {
      throw OdooApiException('Not authenticated');
    }

    final response = await _jsonRpcCall(
      endpoint: '/jsonrpc',
      service: 'object',
      method: 'execute_kw',
      args: [
        _database,
        _userId,
        _sessionId ?? '',
        model,
        'search_count',
        [domain ?? []],
      ],
    );

    return response['result'] as int? ?? 0;
  }

  // ============ Dashboard Data Methods ============

  /// Fetch dashboard statistics
  Future<Map<String, dynamic>> getDashboardStats() async {
    final results = await Future.wait([
      _getSaleOrderStats(),
      _getPurchaseOrderStats(),
      _getInvoiceStats(),
      _getProductStats(),
    ]);

    return {
      'sales': results[0],
      'purchases': results[1],
      'invoices': results[2],
      'products': results[3],
    };
  }

  Future<Map<String, dynamic>> _getSaleOrderStats() async {
    try {
      final totalOrders = await searchCount(
        model: 'sale.order',
        domain: [],
      );
      
      final pendingOrders = await searchCount(
        model: 'sale.order',
        domain: [['state', '=', 'draft']],
      );
      
      final confirmedOrders = await searchCount(
        model: 'sale.order',
        domain: [['state', '=', 'sale']],
      );

      return {
        'total': totalOrders,
        'pending': pendingOrders,
        'confirmed': confirmedOrders,
      };
    } catch (e) {
      return {'total': 0, 'pending': 0, 'confirmed': 0};
    }
  }

  Future<Map<String, dynamic>> _getPurchaseOrderStats() async {
    try {
      final totalOrders = await searchCount(
        model: 'purchase.order',
        domain: [],
      );
      
      final pendingOrders = await searchCount(
        model: 'purchase.order',
        domain: [['state', '=', 'draft']],
      );

      return {
        'total': totalOrders,
        'pending': pendingOrders,
      };
    } catch (e) {
      return {'total': 0, 'pending': 0};
    }
  }

  Future<Map<String, dynamic>> _getInvoiceStats() async {
    try {
      final totalInvoices = await searchCount(
        model: 'account.move',
        domain: [['move_type', '=', 'out_invoice']],
      );
      
      final paidInvoices = await searchCount(
        model: 'account.move',
        domain: [
          ['move_type', '=', 'out_invoice'],
          ['payment_state', '=', 'paid'],
        ],
      );
      
      final unpaidInvoices = await searchCount(
        model: 'account.move',
        domain: [
          ['move_type', '=', 'out_invoice'],
          ['payment_state', '=', 'not_paid'],
        ],
      );

      return {
        'total': totalInvoices,
        'paid': paidInvoices,
        'unpaid': unpaidInvoices,
      };
    } catch (e) {
      return {'total': 0, 'paid': 0, 'unpaid': 0};
    }
  }

  Future<Map<String, dynamic>> _getProductStats() async {
    try {
      final totalProducts = await searchCount(
        model: 'product.product',
        domain: [],
      );

      return {'total': totalProducts};
    } catch (e) {
      return {'total': 0};
    }
  }

  /// Fetch recent orders
  Future<List<Map<String, dynamic>>> getRecentOrders({int limit = 10}) async {
    try {
      return await searchRead(
        model: 'sale.order',
        domain: [],
        fields: ['name', 'partner_id', 'date_order', 'amount_total', 'state'],
        limit: limit,
        order: 'date_order desc',
      );
    } catch (e) {
      return [];
    }
  }

  /// Fetch notifications/activities
  Future<List<Map<String, dynamic>>> getActivities({int limit = 20}) async {
    try {
      return await searchRead(
        model: 'mail.activity',
        domain: [['user_id', '=', _userId]],
        fields: ['summary', 'activity_type_id', 'date_deadline', 'res_model', 'res_id'],
        limit: limit,
        order: 'date_deadline asc',
      );
    } catch (e) {
      return [];
    }
  }

  // ============ Private Methods ============

  /// Make a JSON-RPC call to Odoo
  Future<Map<String, dynamic>> _jsonRpcCall({
    required String endpoint,
    required String service,
    required String method,
    required List<dynamic> args,
  }) async {
    final url = Uri.parse('$_serverUrl$endpoint');
    
    final body = jsonEncode({
      'jsonrpc': '2.0',
      'method': 'call',
      'params': {
        'service': service,
        'method': method,
        'args': args,
      },
      'id': DateTime.now().millisecondsSinceEpoch,
    });

    try {
      final response = await http.post(
        url,
        headers: _headers,
        body: body,
      ).timeout(const Duration(seconds: 30));

      final responseData = jsonDecode(response.body) as Map<String, dynamic>;
      
      // Check for JSON-RPC error
      if (responseData.containsKey('error')) {
        final error = responseData['error'];
        throw OdooApiException(
          error['data']?['message'] ?? error['message'] ?? 'Unknown error',
        );
      }

      // Include headers in response for cookie extraction
      responseData['headers'] = response.headers;
      
      return responseData;
    } on http.ClientException catch (e) {
      throw OdooApiException('Network error: ${e.message}');
    } catch (e) {
      if (e is OdooApiException) rethrow;
      throw OdooApiException('Request failed: $e');
    }
  }

  /// Parse cookies from response headers
  void _parseCookies(String setCookieHeader) {
    _cookies = {};
    
    final cookieParts = setCookieHeader.split(',');
    for (final part in cookieParts) {
      final cookieString = part.split(';').first.trim();
      final equalsIndex = cookieString.indexOf('=');
      if (equalsIndex > 0) {
        final name = cookieString.substring(0, equalsIndex);
        final value = cookieString.substring(equalsIndex + 1);
        _cookies![name] = value;
        
        // Extract session_id specifically
        if (name == 'session_id') {
          _sessionId = value;
        }
      }
    }
  }
}

/// Custom exception for Odoo API errors
class OdooApiException implements Exception {
  final String message;
  
  OdooApiException(this.message);
  
  @override
  String toString() => 'OdooApiException: $message';
}
