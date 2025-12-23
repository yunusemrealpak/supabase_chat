import 'package:powersync/powersync.dart';
import 'package:uuid/uuid.dart';

import '../core/exceptions.dart';
import '../core/result.dart';
import '../models/user_block.dart';

/// Repository for user blocking operations.
class UserBlockRepository {
  final PowerSyncDatabase _db;
  final String Function() _getCurrentUserId;
  final _uuid = const Uuid();

  UserBlockRepository(this._db, this._getCurrentUserId);

  /// Block a user.
  Future<Result<UserBlock>> blockUser(String userId) async {
    final currentUserId = _getCurrentUserId();

    // Cannot block yourself
    if (userId == currentUserId) {
      return Result.failure(
        const ValidationException('Cannot block yourself'),
      );
    }

    try {
      // Check if already blocked
      final existing = await _db.getAll(
        'SELECT * FROM user_blocks WHERE blocker_id = ? AND blocked_id = ?',
        [currentUserId, userId],
      );

      if (existing.isNotEmpty) {
        return Result.success(UserBlock.fromRow(existing.first));
      }

      // Create new block
      final id = _uuid.v4();
      final now = DateTime.now().toUtc().toIso8601String();

      await _db.execute(
        '''
        INSERT INTO user_blocks (id, blocker_id, blocked_id, created_at)
        VALUES (?, ?, ?, ?)
        ''',
        [id, currentUserId, userId, now],
      );

      final result = await _db.getAll(
        'SELECT * FROM user_blocks WHERE id = ?',
        [id],
      );

      return Result.success(UserBlock.fromRow(result.first));
    } catch (e) {
      return Result.failure(
        DatabaseException.writeFailed('user_blocks', e),
      );
    }
  }

  /// Unblock a user.
  Future<Result<bool>> unblockUser(String userId) async {
    try {
      final currentUserId = _getCurrentUserId();

      await _db.execute(
        'DELETE FROM user_blocks WHERE blocker_id = ? AND blocked_id = ?',
        [currentUserId, userId],
      );

      return const Result.success(true);
    } catch (e) {
      return Result.failure(
        DatabaseException.writeFailed('user_blocks', e),
      );
    }
  }

  /// Check if a user is blocked.
  Future<bool> isBlocked(String userId) async {
    final currentUserId = _getCurrentUserId();

    final result = await _db.getAll(
      'SELECT id FROM user_blocks WHERE blocker_id = ? AND blocked_id = ?',
      [currentUserId, userId],
    );

    return result.isNotEmpty;
  }

  /// Check if current user is blocked by another user.
  /// Note: This only works if the data is synced (which it typically isn't for privacy).
  Future<bool> isBlockedBy(String userId) async {
    final currentUserId = _getCurrentUserId();

    final result = await _db.getAll(
      'SELECT id FROM user_blocks WHERE blocker_id = ? AND blocked_id = ?',
      [userId, currentUserId],
    );

    return result.isNotEmpty;
  }

  /// Get all blocked users.
  Future<Result<List<UserBlock>>> getBlockedUsers() async {
    try {
      final currentUserId = _getCurrentUserId();

      final rows = await _db.getAll(
        'SELECT * FROM user_blocks WHERE blocker_id = ? ORDER BY created_at DESC',
        [currentUserId],
      );

      return Result.success(
        rows.map((row) => UserBlock.fromRow(row)).toList(),
      );
    } catch (e) {
      return Result.failure(
        DatabaseException.queryFailed('getBlockedUsers', e),
      );
    }
  }

  /// Get list of blocked user IDs.
  Future<Result<List<String>>> getBlockedUserIds() async {
    try {
      final currentUserId = _getCurrentUserId();

      final rows = await _db.getAll(
        'SELECT blocked_id FROM user_blocks WHERE blocker_id = ?',
        [currentUserId],
      );

      return Result.success(
        rows.map((row) => row['blocked_id'] as String).toList(),
      );
    } catch (e) {
      return Result.failure(
        DatabaseException.queryFailed('getBlockedUserIds', e),
      );
    }
  }

  /// Watch blocked users.
  Stream<List<UserBlock>> watchBlockedUsers() {
    final currentUserId = _getCurrentUserId();

    return _db
        .watch(
          'SELECT * FROM user_blocks WHERE blocker_id = ? ORDER BY created_at DESC',
          parameters: [currentUserId],
        )
        .map((rows) => rows.map((row) => UserBlock.fromRow(row)).toList());
  }

  /// Get the count of blocked users.
  Future<Result<int>> getBlockedCount() async {
    try {
      final currentUserId = _getCurrentUserId();

      final result = await _db.getAll(
        'SELECT COUNT(*) as count FROM user_blocks WHERE blocker_id = ?',
        [currentUserId],
      );

      return Result.success((result.first['count'] as int?) ?? 0);
    } catch (e) {
      return Result.failure(
        DatabaseException.queryFailed('getBlockedCount', e),
      );
    }
  }

  /// Check if any of the given user IDs are blocked.
  Future<Result<Set<String>>> filterBlockedUsers(List<String> userIds) async {
    if (userIds.isEmpty) return const Result.success({});

    try {
      final currentUserId = _getCurrentUserId();
      final placeholders = List.filled(userIds.length, '?').join(', ');

      final rows = await _db.getAll(
        '''
        SELECT blocked_id FROM user_blocks
        WHERE blocker_id = ? AND blocked_id IN ($placeholders)
        ''',
        [currentUserId, ...userIds],
      );

      return Result.success(
        rows.map((row) => row['blocked_id'] as String).toSet(),
      );
    } catch (e) {
      return Result.failure(
        DatabaseException.queryFailed('filterBlockedUsers', e),
      );
    }
  }
}
