import 'package:powersync/powersync.dart';
import 'package:uuid/uuid.dart';

import '../core/exceptions.dart';
import '../core/result.dart';
import '../models/reaction.dart';

/// Repository for reaction operations.
/// Manages emoji reactions on messages.
class ReactionRepository {
  final PowerSyncDatabase _db;
  final String Function() _getCurrentUserId;
  final _uuid = const Uuid();

  ReactionRepository(this._db, this._getCurrentUserId);

  /// Add a reaction to a message.
  /// If the user already reacted with the same emoji, returns existing reaction.
  Future<Result<Reaction>> addReaction(
    String messageId,
    String emoji, {
    String? channelId,
  }) async {
    if (emoji.trim().isEmpty) {
      return Result.failure(
        const ValidationException('Emoji cannot be empty'),
      );
    }

    try {
      final userId = _getCurrentUserId();

      // Check if user already reacted with this emoji
      final existing = await _db.getAll(
        'SELECT * FROM reactions WHERE message_id = ? AND user_id = ? AND emoji = ?',
        [messageId, userId, emoji],
      );

      if (existing.isNotEmpty) {
        return Result.success(Reaction.fromRow(existing.first));
      }

      // Get channel_id from message if not provided
      final resolvedChannelId = channelId ?? await _getChannelIdForMessage(messageId);
      if (resolvedChannelId == null) {
        return Result.failure(NotFoundException.message(messageId));
      }

      // Create new reaction
      final id = _uuid.v4();
      final now = DateTime.now().toUtc().toIso8601String();

      await _db.execute(
        '''
        INSERT INTO reactions (id, channel_id, message_id, user_id, emoji, created_at)
        VALUES (?, ?, ?, ?, ?, ?)
        ''',
        [id, resolvedChannelId, messageId, userId, emoji, now],
      );

      final result = await _db.getAll(
        'SELECT * FROM reactions WHERE id = ?',
        [id],
      );

      return Result.success(Reaction.fromRow(result.first));
    } catch (e) {
      return Result.failure(
        DatabaseException.writeFailed('reactions', e),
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

  /// Remove a reaction from a message.
  Future<Result<bool>> removeReaction(String messageId, String emoji) async {
    try {
      final userId = _getCurrentUserId();

      await _db.execute(
        'DELETE FROM reactions WHERE message_id = ? AND user_id = ? AND emoji = ?',
        [messageId, userId, emoji],
      );

      return const Result.success(true);
    } catch (e) {
      return Result.failure(
        DatabaseException.writeFailed('reactions', e),
      );
    }
  }

  /// Toggle a reaction (add if not exists, remove if exists).
  Future<Result<bool>> toggleReaction(
    String messageId,
    String emoji, {
    String? channelId,
  }) async {
    try {
      final userId = _getCurrentUserId();

      final existing = await _db.getAll(
        'SELECT id FROM reactions WHERE message_id = ? AND user_id = ? AND emoji = ?',
        [messageId, userId, emoji],
      );

      if (existing.isNotEmpty) {
        await removeReaction(messageId, emoji);
        return const Result.success(false); // Removed
      } else {
        await addReaction(messageId, emoji, channelId: channelId);
        return const Result.success(true); // Added
      }
    } catch (e) {
      return Result.failure(
        DatabaseException.writeFailed('reactions', e),
      );
    }
  }

  /// Get all reactions for a message.
  Future<Result<List<Reaction>>> getReactions(String messageId) async {
    try {
      final rows = await _db.getAll(
        'SELECT * FROM reactions WHERE message_id = ? ORDER BY created_at ASC',
        [messageId],
      );
      return Result.success(
        rows.map((row) => Reaction.fromRow(row)).toList(),
      );
    } catch (e) {
      return Result.failure(
        DatabaseException.queryFailed('getReactions', e),
      );
    }
  }

  /// Watch reactions for a message.
  Stream<List<Reaction>> watchReactions(String messageId) {
    return _db
        .watch(
          'SELECT * FROM reactions WHERE message_id = ? ORDER BY created_at ASC',
          parameters: [messageId],
        )
        .map((rows) => rows.map((row) => Reaction.fromRow(row)).toList());
  }

  /// Get reaction summary for a message (grouped by emoji with counts).
  Future<Result<List<ReactionSummary>>> getReactionSummary(
    String messageId,
  ) async {
    try {
      final userId = _getCurrentUserId();

      final rows = await _db.getAll(
        '''
        SELECT emoji, GROUP_CONCAT(user_id) as user_ids, COUNT(*) as count
        FROM reactions
        WHERE message_id = ?
        GROUP BY emoji
        ORDER BY MIN(created_at) ASC
        ''',
        [messageId],
      );

      final summaries = rows.map((row) {
        final userIdsStr = row['user_ids'] as String? ?? '';
        final userIds = userIdsStr.isNotEmpty ? userIdsStr.split(',') : <String>[];

        return ReactionSummary(
          emoji: row['emoji'] as String,
          count: (row['count'] as int?) ?? 0,
          userIds: userIds,
          currentUserReacted: userIds.contains(userId),
        );
      }).toList();

      return Result.success(summaries);
    } catch (e) {
      return Result.failure(
        DatabaseException.queryFailed('getReactionSummary', e),
      );
    }
  }

  /// Watch reaction summary for a message.
  Stream<List<ReactionSummary>> watchReactionSummary(String messageId) {
    final userId = _getCurrentUserId();

    return _db
        .watch(
          '''
          SELECT emoji, GROUP_CONCAT(user_id) as user_ids, COUNT(*) as count
          FROM reactions
          WHERE message_id = ?
          GROUP BY emoji
          ORDER BY MIN(created_at) ASC
          ''',
          parameters: [messageId],
        )
        .map((rows) {
          return rows.map((row) {
            final userIdsStr = row['user_ids'] as String? ?? '';
            final userIds = userIdsStr.isNotEmpty ? userIdsStr.split(',') : <String>[];

            return ReactionSummary(
              emoji: row['emoji'] as String,
              count: (row['count'] as int?) ?? 0,
              userIds: userIds,
              currentUserReacted: userIds.contains(userId),
            );
          }).toList();
        });
  }

  /// Get reactions for multiple messages at once.
  Future<Result<Map<String, List<ReactionSummary>>>> getReactionsBatch(
    List<String> messageIds,
  ) async {
    if (messageIds.isEmpty) return const Result.success({});

    try {
      final userId = _getCurrentUserId();
      final placeholders = List.filled(messageIds.length, '?').join(', ');

      final rows = await _db.getAll(
        '''
        SELECT message_id, emoji, GROUP_CONCAT(user_id) as user_ids, COUNT(*) as count
        FROM reactions
        WHERE message_id IN ($placeholders)
        GROUP BY message_id, emoji
        ORDER BY message_id, MIN(created_at) ASC
        ''',
        messageIds,
      );

      final result = <String, List<ReactionSummary>>{};
      for (final messageId in messageIds) {
        result[messageId] = [];
      }

      for (final row in rows) {
        final messageId = row['message_id'] as String;
        final userIdsStr = row['user_ids'] as String? ?? '';
        final userIds = userIdsStr.isNotEmpty ? userIdsStr.split(',') : <String>[];

        result[messageId]?.add(ReactionSummary(
          emoji: row['emoji'] as String,
          count: (row['count'] as int?) ?? 0,
          userIds: userIds,
          currentUserReacted: userIds.contains(userId),
        ));
      }

      return Result.success(result);
    } catch (e) {
      return Result.failure(
        DatabaseException.queryFailed('getReactionsBatch', e),
      );
    }
  }

  /// Check if current user has reacted with a specific emoji.
  Future<bool> hasReacted(String messageId, String emoji) async {
    final userId = _getCurrentUserId();
    final result = await _db.getAll(
      'SELECT id FROM reactions WHERE message_id = ? AND user_id = ? AND emoji = ?',
      [messageId, userId, emoji],
    );
    return result.isNotEmpty;
  }

  /// Get all emojis the current user has reacted with on a message.
  Future<Result<List<String>>> getUserReactions(String messageId) async {
    try {
      final userId = _getCurrentUserId();
      final rows = await _db.getAll(
        'SELECT emoji FROM reactions WHERE message_id = ? AND user_id = ?',
        [messageId, userId],
      );
      return Result.success(
        rows.map((row) => row['emoji'] as String).toList(),
      );
    } catch (e) {
      return Result.failure(
        DatabaseException.queryFailed('getUserReactions', e),
      );
    }
  }

  /// Remove all reactions by current user on a message.
  Future<Result<int>> removeAllUserReactions(String messageId) async {
    try {
      final userId = _getCurrentUserId();

      // Get count before deletion
      final countResult = await _db.getAll(
        'SELECT COUNT(*) as count FROM reactions WHERE message_id = ? AND user_id = ?',
        [messageId, userId],
      );
      final count = (countResult.first['count'] as int?) ?? 0;

      await _db.execute(
        'DELETE FROM reactions WHERE message_id = ? AND user_id = ?',
        [messageId, userId],
      );

      return Result.success(count);
    } catch (e) {
      return Result.failure(
        DatabaseException.writeFailed('reactions', e),
      );
    }
  }
}
