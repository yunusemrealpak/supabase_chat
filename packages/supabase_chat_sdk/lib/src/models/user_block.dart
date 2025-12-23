/// Represents a user block relationship.
/// The blocker_id user has blocked the blocked_id user.
class UserBlock {
  final String id;
  final String blockerId;
  final String blockedId;
  final DateTime createdAt;

  const UserBlock({
    required this.id,
    required this.blockerId,
    required this.blockedId,
    required this.createdAt,
  });

  /// Creates a UserBlock from a PowerSync row (Map).
  factory UserBlock.fromRow(Map<String, dynamic> row) {
    return UserBlock(
      id: row['id'] as String,
      blockerId: row['blocker_id'] as String,
      blockedId: row['blocked_id'] as String,
      createdAt: _parseDateTime(row['created_at']) ?? DateTime.now(),
    );
  }

  /// Converts UserBlock to a Map for database operations.
  Map<String, dynamic> toRow() {
    return {
      'id': id,
      'blocker_id': blockerId,
      'blocked_id': blockedId,
      'created_at': createdAt.toUtc().toIso8601String(),
    };
  }

  UserBlock copyWith({
    String? id,
    String? blockerId,
    String? blockedId,
    DateTime? createdAt,
  }) {
    return UserBlock(
      id: id ?? this.id,
      blockerId: blockerId ?? this.blockerId,
      blockedId: blockedId ?? this.blockedId,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is UserBlock &&
          runtimeType == other.runtimeType &&
          blockerId == other.blockerId &&
          blockedId == other.blockedId;

  @override
  int get hashCode => Object.hash(blockerId, blockedId);

  @override
  String toString() =>
      'UserBlock(blockerId: $blockerId, blockedId: $blockedId, createdAt: $createdAt)';
}

DateTime? _parseDateTime(dynamic value) {
  if (value == null) return null;
  if (value is DateTime) return value;
  if (value is String) return DateTime.tryParse(value);
  return null;
}
