import 'dart:convert';

/// Message types supported by the chat system.
enum MessageType {
  text,
  image,
  video,
  file,
  system;

  static MessageType fromString(String value) {
    return MessageType.values.firstWhere(
      (e) => e.name == value,
      orElse: () => MessageType.text,
    );
  }
}

/// Message delivery/sync status.
enum MessageStatus {
  /// Message is saved locally, waiting to be synced.
  pending,

  /// Message is being uploaded to server.
  sending,

  /// Message has been successfully synced to server.
  sent,

  /// Message has been delivered to recipient(s).
  delivered,

  /// Message has been read by recipient(s).
  read,

  /// Message failed to send (will retry).
  failed;

  static MessageStatus fromString(String? value) {
    if (value == null) return MessageStatus.sent;
    return MessageStatus.values.firstWhere(
      (e) => e.name == value,
      orElse: () => MessageStatus.sent,
    );
  }

  /// Whether this status indicates the message is still being processed.
  bool get isPending => this == pending || this == sending;

  /// Whether this status indicates successful delivery.
  bool get isDelivered => this == sent || this == delivered || this == read;
}

/// Metadata for a message (attachments, file info, etc.).
class MessageMetadata {
  final String? fileUrl;
  final String? fileName;
  final int? fileSize;
  final String? mimeType;
  final int? width;
  final int? height;
  final Map<String, dynamic>? extra;

  const MessageMetadata({
    this.fileUrl,
    this.fileName,
    this.fileSize,
    this.mimeType,
    this.width,
    this.height,
    this.extra,
  });

  factory MessageMetadata.fromJson(String? json) {
    if (json == null || json.isEmpty) {
      return const MessageMetadata();
    }
    try {
      final map = jsonDecode(json) as Map<String, dynamic>;
      return MessageMetadata(
        fileUrl: map['file_url'] as String?,
        fileName: map['file_name'] as String?,
        fileSize: map['file_size'] as int?,
        mimeType: map['mime_type'] as String?,
        width: map['width'] as int?,
        height: map['height'] as int?,
        extra: map['extra'] as Map<String, dynamic>?,
      );
    } catch (_) {
      return const MessageMetadata();
    }
  }

  String toJson() {
    final map = <String, dynamic>{};
    if (fileUrl != null) map['file_url'] = fileUrl;
    if (fileName != null) map['file_name'] = fileName;
    if (fileSize != null) map['file_size'] = fileSize;
    if (mimeType != null) map['mime_type'] = mimeType;
    if (width != null) map['width'] = width;
    if (height != null) map['height'] = height;
    if (extra != null) map['extra'] = extra;
    return jsonEncode(map);
  }

  bool get isEmpty =>
      fileUrl == null &&
      fileName == null &&
      fileSize == null &&
      mimeType == null;

  bool get hasAttachment => fileUrl != null;

  MessageMetadata copyWith({
    String? fileUrl,
    String? fileName,
    int? fileSize,
    String? mimeType,
    int? width,
    int? height,
    Map<String, dynamic>? extra,
  }) {
    return MessageMetadata(
      fileUrl: fileUrl ?? this.fileUrl,
      fileName: fileName ?? this.fileName,
      fileSize: fileSize ?? this.fileSize,
      mimeType: mimeType ?? this.mimeType,
      width: width ?? this.width,
      height: height ?? this.height,
      extra: extra ?? this.extra,
    );
  }
}

/// Represents a chat message.
class Message {
  final String id;
  final String channelId;
  final String? userId;
  final String? content;
  final MessageType type;
  final MessageStatus status;
  final MessageMetadata metadata;
  final String? parentId;
  final int replyCount;
  final DateTime createdAt;
  final DateTime? updatedAt;

  /// Local-only: Number of send attempts (for retry logic).
  final int sendAttempts;

  /// Local-only: Error message if send failed.
  final String? errorMessage;

  const Message({
    required this.id,
    required this.channelId,
    this.userId,
    this.content,
    this.type = MessageType.text,
    this.status = MessageStatus.sent,
    this.metadata = const MessageMetadata(),
    this.parentId,
    this.replyCount = 0,
    required this.createdAt,
    this.updatedAt,
    this.sendAttempts = 0,
    this.errorMessage,
  });

  /// Creates a Message from a PowerSync row (Map).
  factory Message.fromRow(Map<String, dynamic> row) {
    return Message(
      id: row['id'] as String,
      channelId: row['channel_id'] as String,
      userId: row['user_id'] as String?,
      content: row['content'] as String?,
      type: MessageType.fromString(row['type'] as String? ?? 'text'),
      status: MessageStatus.fromString(row['status'] as String?),
      metadata: MessageMetadata.fromJson(row['metadata'] as String?),
      parentId: row['parent_id'] as String?,
      replyCount: (row['reply_count'] as int?) ?? 0,
      createdAt: _parseDateTime(row['created_at']) ?? DateTime.now(),
      updatedAt: _parseDateTime(row['updated_at']),
      sendAttempts: (row['send_attempts'] as int?) ?? 0,
      errorMessage: row['error_message'] as String?,
    );
  }

  /// Converts Message to a Map for database operations.
  Map<String, dynamic> toRow() {
    return {
      'id': id,
      'channel_id': channelId,
      'user_id': userId,
      'content': content,
      'type': type.name,
      'status': status.name,
      'metadata': metadata.toJson(),
      'parent_id': parentId,
      'reply_count': replyCount,
      'created_at': createdAt.toUtc().toIso8601String(),
      'updated_at': updatedAt?.toUtc().toIso8601String(),
      'send_attempts': sendAttempts,
      'error_message': errorMessage,
    };
  }

  // Type checks
  bool get isText => type == MessageType.text;
  bool get isImage => type == MessageType.image;
  bool get isVideo => type == MessageType.video;
  bool get isFile => type == MessageType.file;
  bool get isSystem => type == MessageType.system;

  // Status checks
  bool get isPending => status.isPending;
  bool get isSent => status == MessageStatus.sent;
  bool get isDelivered => status == MessageStatus.delivered;
  bool get isRead => status == MessageStatus.read;
  bool get isFailed => status == MessageStatus.failed;

  // Other checks
  bool get isReply => parentId != null;
  bool get hasReplies => replyCount > 0;
  bool get isEdited => updatedAt != null;
  bool get canRetry => isFailed && sendAttempts < 3;

  Message copyWith({
    String? id,
    String? channelId,
    String? userId,
    String? content,
    MessageType? type,
    MessageStatus? status,
    MessageMetadata? metadata,
    String? parentId,
    int? replyCount,
    DateTime? createdAt,
    DateTime? updatedAt,
    int? sendAttempts,
    String? errorMessage,
  }) {
    return Message(
      id: id ?? this.id,
      channelId: channelId ?? this.channelId,
      userId: userId ?? this.userId,
      content: content ?? this.content,
      type: type ?? this.type,
      status: status ?? this.status,
      metadata: metadata ?? this.metadata,
      parentId: parentId ?? this.parentId,
      replyCount: replyCount ?? this.replyCount,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      sendAttempts: sendAttempts ?? this.sendAttempts,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Message && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() =>
      'Message(id: $id, channelId: $channelId, type: ${type.name}, status: ${status.name})';
}

DateTime? _parseDateTime(dynamic value) {
  if (value == null) return null;
  if (value is DateTime) return value;
  if (value is String) return DateTime.tryParse(value);
  return null;
}
