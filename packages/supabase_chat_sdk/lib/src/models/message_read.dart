/// Represents a read receipt for a message.
/// Tracks which user read which message and when.
class MessageRead {
  final String id;
  final String channelId;
  final String messageId;
  final String userId;
  final DateTime readAt;

  const MessageRead({
    required this.id,
    required this.channelId,
    required this.messageId,
    required this.userId,
    required this.readAt,
  });

  /// Creates a MessageRead from a PowerSync row (Map).
  factory MessageRead.fromRow(Map<String, dynamic> row) {
    return MessageRead(
      id: row['id'] as String,
      channelId: row['channel_id'] as String,
      messageId: row['message_id'] as String,
      userId: row['user_id'] as String,
      readAt: _parseDateTime(row['read_at']) ?? DateTime.now(),
    );
  }

  /// Converts MessageRead to a Map for database operations.
  Map<String, dynamic> toRow() {
    return {
      'id': id,
      'channel_id': channelId,
      'message_id': messageId,
      'user_id': userId,
      'read_at': readAt.toUtc().toIso8601String(),
    };
  }

  MessageRead copyWith({
    String? id,
    String? channelId,
    String? messageId,
    String? userId,
    DateTime? readAt,
  }) {
    return MessageRead(
      id: id ?? this.id,
      channelId: channelId ?? this.channelId,
      messageId: messageId ?? this.messageId,
      userId: userId ?? this.userId,
      readAt: readAt ?? this.readAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MessageRead &&
          runtimeType == other.runtimeType &&
          messageId == other.messageId &&
          userId == other.userId;

  @override
  int get hashCode => Object.hash(messageId, userId);

  @override
  String toString() =>
      'MessageRead(messageId: $messageId, userId: $userId, readAt: $readAt)';
}

DateTime? _parseDateTime(dynamic value) {
  if (value == null) return null;
  if (value is DateTime) return value;
  if (value is String) return DateTime.tryParse(value);
  return null;
}
