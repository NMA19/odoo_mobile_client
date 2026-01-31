/// User model representing an authenticated Odoo user
class User {
  final int id;
  final String name;
  final String email;
  final String? imageUrl;
  final int? partnerId;
  final int? companyId;
  final String? companyName;
  final List<int>? companyIds;
  final String? lang;
  final String? tz;

  User({
    required this.id,
    required this.name,
    required this.email,
    this.imageUrl,
    this.partnerId,
    this.companyId,
    this.companyName,
    this.companyIds,
    this.lang,
    this.tz,
  });

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['uid'] ?? json['id'] ?? 0,
      name: json['name'] ?? json['username'] ?? '',
      email: json['email'] ?? json['login'] ?? '',
      imageUrl: json['image_url'],
      partnerId: json['partner_id'] is List 
          ? json['partner_id'][0] 
          : json['partner_id'],
      companyId: json['company_id'] is List 
          ? json['company_id'][0] 
          : json['company_id'],
      companyName: json['company_id'] is List 
          ? json['company_id'][1] 
          : json['company_name'],
      companyIds: json['company_ids'] != null 
          ? List<int>.from(json['company_ids']) 
          : null,
      lang: json['lang'],
      tz: json['tz'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'image_url': imageUrl,
      'partner_id': partnerId,
      'company_id': companyId,
      'company_name': companyName,
      'company_ids': companyIds,
      'lang': lang,
      'tz': tz,
    };
  }

  User copyWith({
    int? id,
    String? name,
    String? email,
    String? imageUrl,
    int? partnerId,
    int? companyId,
    String? companyName,
    List<int>? companyIds,
    String? lang,
    String? tz,
  }) {
    return User(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      imageUrl: imageUrl ?? this.imageUrl,
      partnerId: partnerId ?? this.partnerId,
      companyId: companyId ?? this.companyId,
      companyName: companyName ?? this.companyName,
      companyIds: companyIds ?? this.companyIds,
      lang: lang ?? this.lang,
      tz: tz ?? this.tz,
    );
  }

  @override
  String toString() => 'User(id: $id, name: $name, email: $email)';
}

/// Session model for storing authentication session data
class OdooSession {
  final int userId;
  final String sessionId;
  final String database;
  final String serverUrl;
  final DateTime expiresAt;
  final Map<String, String>? cookies;

  OdooSession({
    required this.userId,
    required this.sessionId,
    required this.database,
    required this.serverUrl,
    required this.expiresAt,
    this.cookies,
  });

  bool get isExpired => DateTime.now().isAfter(expiresAt);
  bool get isValid => !isExpired && sessionId.isNotEmpty;

  factory OdooSession.fromJson(Map<String, dynamic> json) {
    return OdooSession(
      userId: json['user_id'] ?? 0,
      sessionId: json['session_id'] ?? '',
      database: json['database'] ?? '',
      serverUrl: json['server_url'] ?? '',
      expiresAt: json['expires_at'] != null 
          ? DateTime.parse(json['expires_at']) 
          : DateTime.now().add(const Duration(hours: 24)),
      cookies: json['cookies'] != null 
          ? Map<String, String>.from(json['cookies']) 
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'user_id': userId,
      'session_id': sessionId,
      'database': database,
      'server_url': serverUrl,
      'expires_at': expiresAt.toIso8601String(),
      'cookies': cookies,
    };
  }

  @override
  String toString() => 'OdooSession(userId: $userId, database: $database)';
}
