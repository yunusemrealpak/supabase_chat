/// Role types for channel members.
enum MemberRole {
  admin,
  moderator,
  member;

  static MemberRole fromString(String value) {
    return MemberRole.values.firstWhere(
      (e) => e.name == value,
      orElse: () => MemberRole.member,
    );
  }
}

/// Represents a user's membership in a channel.
class ChannelMember {
  final String id; // PowerSync synthetic ID
  final String channelId;
  final String userId;
  final MemberRole role;
  final DateTime? lastReadAt;
  final DateTime joinedAt;

  const ChannelMember({
    required this.id,
    required this.channelId,
    required this.userId,
    this.role = MemberRole.member,
    this.lastReadAt,
    required this.joinedAt,
  });

  /// Creates a ChannelMember from a PowerSync row (Map).
  factory ChannelMember.fromRow(Map<String, dynamic> row) {
    return ChannelMember(
      id: row['id'] as String,
      channelId: row['channel_id'] as String,
      userId: row['user_id'] as String,
      role: MemberRole.fromString(row['role'] as String? ?? 'member'),
      lastReadAt: _parseDateTime(row['last_read_at']),
      joinedAt: _parseDateTime(row['joined_at']) ?? DateTime.now(),
    );
  }

  /// Converts ChannelMember to a Map for database operations.
  Map<String, dynamic> toRow() {
    return {
      'id': id,
      'channel_id': channelId,
      'user_id': userId,
      'role': role.name,
      'last_read_at': lastReadAt?.toUtc().toIso8601String(),
      'joined_at': joinedAt.toUtc().toIso8601String(),
    };
  }

  bool get isAdmin => role == MemberRole.admin;
  bool get isModerator => role == MemberRole.moderator;
  bool get canModerate => isAdmin || isModerator;
  bool get canManageMembers => isAdmin || isModerator;

  ChannelMember copyWith({
    String? id,
    String? channelId,
    String? userId,
    MemberRole? role,
    DateTime? lastReadAt,
    DateTime? joinedAt,
  }) {
    return ChannelMember(
      id: id ?? this.id,
      channelId: channelId ?? this.channelId,
      userId: userId ?? this.userId,
      role: role ?? this.role,
      lastReadAt: lastReadAt ?? this.lastReadAt,
      joinedAt: joinedAt ?? this.joinedAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ChannelMember &&
          runtimeType == other.runtimeType &&
          channelId == other.channelId &&
          userId == other.userId;

  @override
  int get hashCode => Object.hash(channelId, userId);

  @override
  String toString() =>
      'ChannelMember(channelId: $channelId, userId: $userId, role: ${role.name})';
}

DateTime? _parseDateTime(dynamic value) {
  if (value == null) return null;
  if (value is DateTime) return value;
  if (value is String) return DateTime.tryParse(value);
  return null;
}
