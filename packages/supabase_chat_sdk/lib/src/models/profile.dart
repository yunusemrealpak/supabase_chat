import 'dart:convert';

/// User presence/online status.
enum UserStatus {
  online,
  offline,
  away,
  busy;

  static UserStatus fromString(String? value) {
    if (value == null) return UserStatus.offline;
    return UserStatus.values.firstWhere(
      (e) => e.name == value,
      orElse: () => UserStatus.offline,
    );
  }

  bool get isOnline => this == online;
  bool get isAvailable => this == online || this == away;
}

/// Profile metadata for custom user attributes.
/// Flexible Map wrapper - each project can define their own structure.
///
/// Example usage:
/// ```dart
/// // Access data
/// final isPremium = profile.metadata['is_premium'] as bool? ?? false;
/// final badge = profile.metadata['badge'] as String?;
/// final badges = profile.metadata.getList<String>('badges');
///
/// // Update metadata
/// await profileRepository.updateMetadata(userId, {
///   'is_premium': true,
///   'badge': 'gold',
///   'avatar_frame': 'premium_gold',
/// });
/// ```
class ProfileMetadata {
  final Map<String, dynamic> _data;

  const ProfileMetadata([Map<String, dynamic>? data]) : _data = data ?? const {};

  factory ProfileMetadata.fromJson(String? json) {
    if (json == null || json.isEmpty) {
      return const ProfileMetadata();
    }
    try {
      final map = jsonDecode(json) as Map<String, dynamic>;
      return ProfileMetadata(map);
    } catch (_) {
      return const ProfileMetadata();
    }
  }

  String toJson() => jsonEncode(_data);

  bool get isEmpty => _data.isEmpty;

  /// Access raw data map
  Map<String, dynamic> get data => Map.unmodifiable(_data);

  /// Get a value by key
  T? get<T>(String key) => _data[key] as T?;

  /// Get a value by key with default
  T getOr<T>(String key, T defaultValue) => (_data[key] as T?) ?? defaultValue;

  /// Get a list by key
  List<T> getList<T>(String key) {
    final value = _data[key];
    if (value is List) {
      return value.cast<T>();
    }
    return [];
  }

  /// Operator [] for convenient access
  dynamic operator [](String key) => _data[key];

  /// Check if key exists
  bool containsKey(String key) => _data.containsKey(key);

  /// Create a new ProfileMetadata with updated values
  ProfileMetadata copyWith(Map<String, dynamic> updates) {
    return ProfileMetadata({..._data, ...updates});
  }

  /// Create a new ProfileMetadata with a key removed
  ProfileMetadata without(String key) {
    final newData = Map<String, dynamic>.from(_data);
    newData.remove(key);
    return ProfileMetadata(newData);
  }

  @override
  String toString() => 'ProfileMetadata($_data)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ProfileMetadata &&
          runtimeType == other.runtimeType &&
          _mapEquals(_data, other._data);

  @override
  int get hashCode => _data.hashCode;

  static bool _mapEquals(Map a, Map b) {
    if (a.length != b.length) return false;
    for (final key in a.keys) {
      if (!b.containsKey(key) || a[key] != b[key]) return false;
    }
    return true;
  }
}

/// Represents a user profile in the chat system.
class Profile {
  final String id;
  final String? username;
  final String? avatarUrl;
  final UserStatus status;
  final DateTime? lastSeenAt;
  final ProfileMetadata metadata;
  final DateTime createdAt;

  const Profile({
    required this.id,
    this.username,
    this.avatarUrl,
    this.status = UserStatus.offline,
    this.lastSeenAt,
    this.metadata = const ProfileMetadata(),
    required this.createdAt,
  });

  /// Creates a Profile from a PowerSync row (Map).
  factory Profile.fromRow(Map<String, dynamic> row) {
    return Profile(
      id: row['id'] as String,
      username: row['username'] as String?,
      avatarUrl: row['avatar_url'] as String?,
      status: UserStatus.fromString(row['status'] as String?),
      lastSeenAt: _parseDateTime(row['last_seen_at']),
      metadata: ProfileMetadata.fromJson(row['metadata'] as String?),
      createdAt: _parseDateTime(row['created_at']) ?? DateTime.now(),
    );
  }

  /// Converts Profile to a Map for database operations.
  Map<String, dynamic> toRow() {
    return {
      'id': id,
      'username': username,
      'avatar_url': avatarUrl,
      'status': status.name,
      'last_seen_at': lastSeenAt?.toUtc().toIso8601String(),
      'metadata': metadata.isEmpty ? null : metadata.toJson(),
      'created_at': createdAt.toUtc().toIso8601String(),
    };
  }

  bool get isOnline => status.isOnline;
  bool get isAvailable => status.isAvailable;

  /// Display name for UI - returns username or a fallback.
  String get displayName => username ?? 'User $id';

  Profile copyWith({
    String? id,
    String? username,
    String? avatarUrl,
    UserStatus? status,
    DateTime? lastSeenAt,
    ProfileMetadata? metadata,
    DateTime? createdAt,
  }) {
    return Profile(
      id: id ?? this.id,
      username: username ?? this.username,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      status: status ?? this.status,
      lastSeenAt: lastSeenAt ?? this.lastSeenAt,
      metadata: metadata ?? this.metadata,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Profile && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'Profile(id: $id, username: $username, status: ${status.name})';
}

DateTime? _parseDateTime(dynamic value) {
  if (value == null) return null;
  if (value is DateTime) return value;
  if (value is String) return DateTime.tryParse(value);
  return null;
}
