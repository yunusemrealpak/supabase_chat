import 'package:powersync/powersync.dart';
import 'package:uuid/uuid.dart';

import '../core/exceptions.dart';
import '../core/result.dart';
import '../models/message.dart';

/// Repository for message-related database operations.
/// All operations are performed on the local PowerSync database (offline-first).
class MessageRepository {
  final PowerSyncDatabase _db;
  final String Function() _getCurrentUserId;
  final _uuid = const Uuid();

  MessageRepository(this._db, this._getCurrentUserId);

  /// Watch messages in a channel, ordered by created_at descending.
  /// Returns newest messages first for efficient list rendering.
  Stream<List<Message>> watchMessages(String channelId, {int limit = 50}) {
    return _db
        .watch(
          '''
          SELECT * FROM messages
          WHERE channel_id = ? AND parent_id IS NULL
          ORDER BY created_at DESC
          LIMIT ?
          ''',
          parameters: [channelId, limit],
        )
        .map((rows) => rows.map((row) => Message.fromRow(row)).toList());
  }

  /// Watch messages with pagination support.
  Stream<List<Message>> watchMessagesPaginated(
    String channelId, {
    required int limit,
    String? beforeMessageId,
  }) {
    if (beforeMessageId == null) {
      return watchMessages(channelId, limit: limit);
    }

    return _db
        .watch(
          '''
          SELECT m1.* FROM messages m1
          WHERE m1.channel_id = ?
            AND m1.parent_id IS NULL
            AND m1.created_at < (
              SELECT created_at FROM messages WHERE id = ?
            )
          ORDER BY m1.created_at DESC
          LIMIT ?
          ''',
          parameters: [channelId, beforeMessageId, limit],
        )
        .map((rows) => rows.map((row) => Message.fromRow(row)).toList());
  }

  /// Get a single message by ID.
  Future<Result<Message>> getMessage(String messageId) async {
    try {
      final rows = await _db.getAll(
        'SELECT * FROM messages WHERE id = ?',
        [messageId],
      );
      if (rows.isEmpty) {
        return Result.failure(NotFoundException.message(messageId));
      }
      return Result.success(Message.fromRow(rows.first));
    } catch (e, st) {
      return Result.failure(
        DatabaseException.queryFailed('getMessage', e),
      );
    }
  }

  /// Send a new message to a channel.
  /// The message is immediately written to local DB with 'pending' status.
  /// PowerSync will sync it to Supabase when online.
  Future<Result<Message>> sendMessage({
    required String channelId,
    required String content,
    MessageType type = MessageType.text,
    MessageMetadata? metadata,
    String? parentId,
  }) async {
    // Validate input
    if (content.trim().isEmpty && type == MessageType.text) {
      return Result.failure(
        const ValidationException('Message content cannot be empty'),
      );
    }

    try {
      final messageId = _uuid.v4();
      final userId = _getCurrentUserId();
      final now = DateTime.now().toUtc();
      final nowStr = now.toIso8601String();

      final message = Message(
        id: messageId,
        channelId: channelId,
        userId: userId,
        content: content,
        type: type,
        status: MessageStatus.pending,
        metadata: metadata ?? const MessageMetadata(),
        parentId: parentId,
        replyCount: 0,
        createdAt: now,
        sendAttempts: 0,
      );

      await _db.execute(
        '''
        INSERT INTO messages (id, channel_id, user_id, content, type, status, metadata, parent_id, reply_count, created_at, send_attempts)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
        ''',
        [
          message.id,
          message.channelId,
          message.userId,
          message.content,
          message.type.name,
          message.status.name,
          message.metadata.toJson(),
          message.parentId,
          message.replyCount,
          nowStr,
          0,
        ],
      );

      // Update channel's last_message_at
      await _db.execute(
        'UPDATE channels SET last_message_at = ? WHERE id = ?',
        [nowStr, channelId],
      );

      // If this is a reply, increment parent's reply_count
      if (parentId != null) {
        await _db.execute(
          'UPDATE messages SET reply_count = reply_count + 1 WHERE id = ?',
          [parentId],
        );
      }

      return Result.success(message);
    } catch (e, st) {
      return Result.failure(
        DatabaseException.writeFailed('messages', e),
      );
    }
  }

  /// Update message status (used internally for sync tracking).
  Future<Result<void>> updateMessageStatus(
    String messageId,
    MessageStatus status, {
    String? errorMessage,
    int? sendAttempts,
  }) async {
    try {
      final updates = <String>['status = ?'];
      final params = <Object?>[status.name];

      if (errorMessage != null) {
        updates.add('error_message = ?');
        params.add(errorMessage);
      }

      if (sendAttempts != null) {
        updates.add('send_attempts = ?');
        params.add(sendAttempts);
      }

      params.add(messageId);

      await _db.execute(
        'UPDATE messages SET ${updates.join(', ')} WHERE id = ?',
        params,
      );

      return const Result.success(null);
    } catch (e, st) {
      return Result.failure(DatabaseException.writeFailed('messages', e));
    }
  }

  /// Mark a message as sent (called after successful sync).
  Future<Result<void>> markAsSent(String messageId) {
    return updateMessageStatus(messageId, MessageStatus.sent);
  }

  /// Mark a message as failed (called after sync failure).
  Future<Result<void>> markAsFailed(
    String messageId,
    String error,
    int attempts,
  ) {
    return updateMessageStatus(
      messageId,
      MessageStatus.failed,
      errorMessage: error,
      sendAttempts: attempts,
    );
  }

  /// Retry sending a failed message.
  Future<Result<Message>> retryMessage(String messageId) async {
    final result = await getMessage(messageId);

    return result.flatMap((message) {
      if (!message.isFailed) {
        return Result.failure(
          const ValidationException('Only failed messages can be retried'),
        );
      }

      if (!message.canRetry) {
        return Result.failure(
          const ValidationException('Maximum retry attempts reached'),
        );
      }

      // Reset status to pending for retry
      updateMessageStatus(
        messageId,
        MessageStatus.pending,
        sendAttempts: message.sendAttempts + 1,
      );

      return Result.success(message.copyWith(status: MessageStatus.pending));
    });
  }

  /// Get all failed messages (for retry queue).
  Future<Result<List<Message>>> getFailedMessages() async {
    try {
      final rows = await _db.getAll(
        '''
        SELECT * FROM messages
        WHERE status = ? AND send_attempts < 3
        ORDER BY created_at ASC
        ''',
        [MessageStatus.failed.name],
      );
      return Result.success(
        rows.map((row) => Message.fromRow(row)).toList(),
      );
    } catch (e, st) {
      return Result.failure(DatabaseException.queryFailed('getFailedMessages', e));
    }
  }

  /// Update an existing message content.
  Future<Result<Message>> updateMessage(
    String messageId,
    String newContent,
  ) async {
    if (newContent.trim().isEmpty) {
      return Result.failure(
        const ValidationException('Message content cannot be empty'),
      );
    }

    try {
      final userId = _getCurrentUserId();
      final now = DateTime.now().toUtc().toIso8601String();

      // Only allow updating own messages
      final existing = await getMessage(messageId);
      if (existing.isFailure) return Result.failure(existing.exceptionOrNull!);

      if (existing.valueOrNull?.userId != userId) {
        return Result.failure(PermissionException.notOwner());
      }

      await _db.execute(
        'UPDATE messages SET content = ?, updated_at = ? WHERE id = ? AND user_id = ?',
        [newContent, now, messageId, userId],
      );

      return getMessage(messageId);
    } catch (e, st) {
      return Result.failure(DatabaseException.writeFailed('messages', e));
    }
  }

  /// Delete a message.
  Future<Result<bool>> deleteMessage(String messageId) async {
    try {
      final userId = _getCurrentUserId();

      // Only allow deleting own messages
      final existing = await getMessage(messageId);
      if (existing.isFailure) return Result.failure(existing.exceptionOrNull!);

      final message = existing.valueOrNull!;
      if (message.userId != userId) {
        return Result.failure(PermissionException.notOwner());
      }

      // If this message has a parent, decrement parent's reply_count
      if (message.parentId != null) {
        await _db.execute(
          'UPDATE messages SET reply_count = reply_count - 1 WHERE id = ? AND reply_count > 0',
          [message.parentId],
        );
      }

      await _db.execute(
        'DELETE FROM messages WHERE id = ? AND user_id = ?',
        [messageId, userId],
      );

      return const Result.success(true);
    } catch (e, st) {
      return Result.failure(DatabaseException.writeFailed('messages', e));
    }
  }

  /// Watch replies to a specific message (thread).
  Stream<List<Message>> watchReplies(String parentMessageId) {
    return _db
        .watch(
          '''
          SELECT * FROM messages
          WHERE parent_id = ?
          ORDER BY created_at ASC
          ''',
          parameters: [parentMessageId],
        )
        .map((rows) => rows.map((row) => Message.fromRow(row)).toList());
  }

  /// Get total message count in a channel.
  Future<int> getMessageCount(String channelId) async {
    try {
      final result = await _db.getAll(
        'SELECT COUNT(*) as count FROM messages WHERE channel_id = ?',
        [channelId],
      );
      return (result.first['count'] as int?) ?? 0;
    } catch (_) {
      return 0;
    }
  }

  /// Search messages by content.
  Future<Result<List<Message>>> searchMessages(
    String channelId,
    String query, {
    int limit = 20,
  }) async {
    if (query.trim().isEmpty) {
      return const Result.success([]);
    }

    try {
      final rows = await _db.getAll(
        '''
        SELECT * FROM messages
        WHERE channel_id = ? AND content LIKE ?
        ORDER BY created_at DESC
        LIMIT ?
        ''',
        [channelId, '%$query%', limit],
      );
      return Result.success(
        rows.map((row) => Message.fromRow(row)).toList(),
      );
    } catch (e, st) {
      return Result.failure(DatabaseException.queryFailed('searchMessages', e));
    }
  }
}
