import 'package:powersync/powersync.dart';
import 'package:uuid/uuid.dart';

import '../core/exceptions.dart';
import '../core/result.dart';
import '../models/message_read.dart';

/// Repository for read receipt operations.
/// Tracks which users have read which messages.
class ReadReceiptRepository {
  final PowerSyncDatabase _db;
  final String Function() _getCurrentUserId;
  final _uuid = const Uuid();

  ReadReceiptRepository(this._db, this._getCurrentUserId);

  /// Mark a message as read by the current user.
  /// Idempotent - calling multiple times has no effect.
  Future<Result<MessageRead>> markAsRead(
    String messageId, {
    String? channelId,
  }) async {
    try {
      final userId = _getCurrentUserId();

      // Check if already read
      final existing = await _db.getAll(
        'SELECT * FROM message_reads WHERE message_id = ? AND user_id = ?',
        [messageId, userId],
      );

      if (existing.isNotEmpty) {
        return Result.success(MessageRead.fromRow(existing.first));
      }

      // Get channel_id from message if not provided
      final resolvedChannelId = channelId ?? await _getChannelIdForMessage(messageId);
      if (resolvedChannelId == null) {
        return Result.failure(NotFoundException.message(messageId));
      }

      // Create new read receipt
      final id = _uuid.v4();
      final now = DateTime.now().toUtc().toIso8601String();

      await _db.execute(
        '''
        INSERT INTO message_reads (id, channel_id, message_id, user_id, read_at)
        VALUES (?, ?, ?, ?, ?)
        ''',
        [id, resolvedChannelId, messageId, userId, now],
      );

      final result = await _db.getAll(
        'SELECT * FROM message_reads WHERE id = ?',
        [id],
      );

      return Result.success(MessageRead.fromRow(result.first));
    } catch (e) {
      return Result.failure(
        DatabaseException.writeFailed('message_reads', e),
      );
    }
  }

  /// Helper to get channel_id from a message.
  Future<String?> _getChannelIdForMessage(String messageId) async {
    final result = await _db.getAll(
      'SELECT channel_id FROM messages WHERE id = ?',
      [messageId],
    );
    if (result.isEmpty) return null;
    return result.first['channel_id'] as String?;
  }

  /// Mark multiple messages as read by the current user.
  /// Useful for marking all visible messages as read.
  /// If channelId is provided, it will be used for all messages.
  Future<Result<int>> markMultipleAsRead(
    List<String> messageIds, {
    String? channelId,
  }) async {
    if (messageIds.isEmpty) return const Result.success(0);

    try {
      final userId = _getCurrentUserId();
      final now = DateTime.now().toUtc().toIso8601String();
      var count = 0;

      for (final messageId in messageIds) {
        // Check if already read
        final existing = await _db.getAll(
          'SELECT id FROM message_reads WHERE message_id = ? AND user_id = ?',
          [messageId, userId],
        );

        if (existing.isEmpty) {
          // Get channel_id from message if not provided
          final resolvedChannelId = channelId ?? await _getChannelIdForMessage(messageId);
          if (resolvedChannelId == null) continue;

          final id = _uuid.v4();
          await _db.execute(
            '''
            INSERT INTO message_reads (id, channel_id, message_id, user_id, read_at)
            VALUES (?, ?, ?, ?, ?)
            ''',
            [id, resolvedChannelId, messageId, userId, now],
          );
          count++;
        }
      }

      return Result.success(count);
    } catch (e) {
      return Result.failure(
        DatabaseException.writeFailed('message_reads', e),
      );
    }
  }

  /// Mark all messages in a channel as read up to a certain message.
  Future<Result<int>> markChannelAsRead(
    String channelId, {
    String? upToMessageId,
  }) async {
    try {
      final userId = _getCurrentUserId();
      final now = DateTime.now().toUtc().toIso8601String();

      // Get unread messages in channel
      String query;
      List<Object?> params;

      if (upToMessageId != null) {
        // Get the timestamp of the target message
        final targetMessage = await _db.getAll(
          'SELECT created_at FROM messages WHERE id = ?',
          [upToMessageId],
        );

        if (targetMessage.isEmpty) {
          return Result.failure(NotFoundException.message(upToMessageId));
        }

        final targetTime = targetMessage.first['created_at'];

        query = '''
          SELECT m.id FROM messages m
          LEFT JOIN message_reads mr ON mr.message_id = m.id AND mr.user_id = ?
          WHERE m.channel_id = ?
            AND m.user_id != ?
            AND mr.id IS NULL
            AND m.created_at <= ?
        ''';
        params = [userId, channelId, userId, targetTime];
      } else {
        query = '''
          SELECT m.id FROM messages m
          LEFT JOIN message_reads mr ON mr.message_id = m.id AND mr.user_id = ?
          WHERE m.channel_id = ?
            AND m.user_id != ?
            AND mr.id IS NULL
        ''';
        params = [userId, channelId, userId];
      }

      final unreadMessages = await _db.getAll(query, params);
      var count = 0;

      for (final row in unreadMessages) {
        final messageId = row['id'] as String;
        final id = _uuid.v4();
        await _db.execute(
          '''
          INSERT INTO message_reads (id, channel_id, message_id, user_id, read_at)
          VALUES (?, ?, ?, ?, ?)
          ''',
          [id, channelId, messageId, userId, now],
        );
        count++;
      }

      return Result.success(count);
    } catch (e) {
      return Result.failure(
        DatabaseException.writeFailed('message_reads', e),
      );
    }
  }

  /// Get all read receipts for a message.
  Future<Result<List<MessageRead>>> getReadReceipts(String messageId) async {
    try {
      final rows = await _db.getAll(
        'SELECT * FROM message_reads WHERE message_id = ? ORDER BY read_at ASC',
        [messageId],
      );
      return Result.success(
        rows.map((row) => MessageRead.fromRow(row)).toList(),
      );
    } catch (e) {
      return Result.failure(
        DatabaseException.queryFailed('getReadReceipts', e),
      );
    }
  }

  /// Watch read receipts for a message.
  Stream<List<MessageRead>> watchReadReceipts(String messageId) {
    return _db
        .watch(
          'SELECT * FROM message_reads WHERE message_id = ? ORDER BY read_at ASC',
          parameters: [messageId],
        )
        .map((rows) => rows.map((row) => MessageRead.fromRow(row)).toList());
  }

  /// Get the count of users who have read a message.
  Future<Result<int>> getReadCount(String messageId) async {
    try {
      final result = await _db.getAll(
        'SELECT COUNT(*) as count FROM message_reads WHERE message_id = ?',
        [messageId],
      );
      return Result.success((result.first['count'] as int?) ?? 0);
    } catch (e) {
      return Result.failure(
        DatabaseException.queryFailed('getReadCount', e),
      );
    }
  }

  /// Check if the current user has read a message.
  Future<bool> hasRead(String messageId) async {
    final userId = _getCurrentUserId();
    final result = await _db.getAll(
      'SELECT id FROM message_reads WHERE message_id = ? AND user_id = ?',
      [messageId, userId],
    );
    return result.isNotEmpty;
  }

  /// Get user IDs who have read a message.
  Future<Result<List<String>>> getReaderIds(String messageId) async {
    try {
      final rows = await _db.getAll(
        'SELECT user_id FROM message_reads WHERE message_id = ?',
        [messageId],
      );
      return Result.success(
        rows.map((row) => row['user_id'] as String).toList(),
      );
    } catch (e) {
      return Result.failure(
        DatabaseException.queryFailed('getReaderIds', e),
      );
    }
  }

  /// Get read status for multiple messages at once.
  /// Returns a map of messageId -> list of user IDs who read it.
  Future<Result<Map<String, List<String>>>> getReadStatusBatch(
    List<String> messageIds,
  ) async {
    if (messageIds.isEmpty) return const Result.success({});

    try {
      final placeholders = List.filled(messageIds.length, '?').join(', ');
      final rows = await _db.getAll(
        'SELECT message_id, user_id FROM message_reads WHERE message_id IN ($placeholders)',
        messageIds,
      );

      final result = <String, List<String>>{};
      for (final messageId in messageIds) {
        result[messageId] = [];
      }

      for (final row in rows) {
        final messageId = row['message_id'] as String;
        final userId = row['user_id'] as String;
        result[messageId]?.add(userId);
      }

      return Result.success(result);
    } catch (e) {
      return Result.failure(
        DatabaseException.queryFailed('getReadStatusBatch', e),
      );
    }
  }
}
