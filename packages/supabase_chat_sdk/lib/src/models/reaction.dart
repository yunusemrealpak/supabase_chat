/// Represents an emoji reaction on a message.
class Reaction {
  final String id;
  final String channelId;
  final String messageId;
  final String userId;
  final String emoji;
  final DateTime createdAt;

  const Reaction({
    required this.id,
    required this.channelId,
    required this.messageId,
    required this.userId,
    required this.emoji,
    required this.createdAt,
  });

  /// Creates a Reaction from a PowerSync row (Map).
  factory Reaction.fromRow(Map<String, dynamic> row) {
    return Reaction(
      id: row['id'] as String,
      channelId: row['channel_id'] as String,
      messageId: row['message_id'] as String,
      userId: row['user_id'] as String,
      emoji: row['emoji'] as String,
      createdAt: _parseDateTime(row['created_at']) ?? DateTime.now(),
    );
  }

  /// Converts Reaction to a Map for database operations.
  Map<String, dynamic> toRow() {
    return {
      'id': id,
      'channel_id': channelId,
      'message_id': messageId,
      'user_id': userId,
      'emoji': emoji,
      'created_at': createdAt.toUtc().toIso8601String(),
    };
  }

  Reaction copyWith({
    String? id,
    String? channelId,
    String? messageId,
    String? userId,
    String? emoji,
    DateTime? createdAt,
  }) {
    return Reaction(
      id: id ?? this.id,
      channelId: channelId ?? this.channelId,
      messageId: messageId ?? this.messageId,
      userId: userId ?? this.userId,
      emoji: emoji ?? this.emoji,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Reaction &&
          runtimeType == other.runtimeType &&
          messageId == other.messageId &&
          userId == other.userId &&
          emoji == other.emoji;

  @override
  int get hashCode => Object.hash(messageId, userId, emoji);

  @override
  String toString() =>
      'Reaction(messageId: $messageId, userId: $userId, emoji: $emoji)';
}

/// Aggregated reaction count for display.
class ReactionSummary {
  final String emoji;
  final int count;
  final List<String> userIds;
  final bool currentUserReacted;

  const ReactionSummary({
    required this.emoji,
    required this.count,
    required this.userIds,
    required this.currentUserReacted,
  });

  @override
  String toString() =>
      'ReactionSummary(emoji: $emoji, count: $count, currentUserReacted: $currentUserReacted)';
}

DateTime? _parseDateTime(dynamic value) {
  if (value == null) return null;
  if (value is DateTime) return value;
  if (value is String) return DateTime.tryParse(value);
  return null;
}
