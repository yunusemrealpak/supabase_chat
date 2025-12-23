import 'package:powersync/powersync.dart';

import '../core/exceptions.dart';
import '../core/result.dart';
import '../models/profile.dart';

/// Repository for profile-related database operations.
class ProfileRepository {
  final PowerSyncDatabase _db;

  ProfileRepository(this._db);

  /// Get a profile by user ID.
  Future<Result<Profile>> getProfile(String userId) async {
    try {
      final rows = await _db.getAll(
        'SELECT * FROM profiles WHERE id = ?',
        [userId],
      );
      if (rows.isEmpty) {
        return Result.failure(NotFoundException.user(userId));
      }
      return Result.success(Profile.fromRow(rows.first));
    } catch (e) {
      return Result.failure(
        DatabaseException.queryFailed('getProfile', e),
      );
    }
  }

  /// Watch a profile by user ID.
  Stream<Profile?> watchProfile(String userId) {
    return _db
        .watch(
          'SELECT * FROM profiles WHERE id = ?',
          parameters: [userId],
        )
        .map((rows) {
          if (rows.isEmpty) return null;
          return Profile.fromRow(rows.first);
        });
  }

  /// Get multiple profiles by user IDs.
  Future<Result<List<Profile>>> getProfiles(List<String> userIds) async {
    if (userIds.isEmpty) return const Result.success([]);

    try {
      final placeholders = List.filled(userIds.length, '?').join(', ');
      final rows = await _db.getAll(
        'SELECT * FROM profiles WHERE id IN ($placeholders)',
        userIds,
      );
      return Result.success(
        rows.map((row) => Profile.fromRow(row)).toList(),
      );
    } catch (e) {
      return Result.failure(
        DatabaseException.queryFailed('getProfiles', e),
      );
    }
  }

  /// Watch multiple profiles.
  Stream<List<Profile>> watchProfiles(List<String> userIds) {
    if (userIds.isEmpty) {
      return Stream.value([]);
    }

    final placeholders = List.filled(userIds.length, '?').join(', ');
    return _db
        .watch(
          'SELECT * FROM profiles WHERE id IN ($placeholders)',
          parameters: userIds,
        )
        .map((rows) => rows.map((row) => Profile.fromRow(row)).toList());
  }

  /// Update current user's profile status.
  Future<Result<void>> updateStatus(String userId, UserStatus status) async {
    try {
      final now = DateTime.now().toUtc().toIso8601String();

      await _db.execute(
        'UPDATE profiles SET status = ?, last_seen_at = ? WHERE id = ?',
        [status.name, now, userId],
      );

      return const Result.success(null);
    } catch (e) {
      return Result.failure(
        DatabaseException.writeFailed('profiles', e),
      );
    }
  }

  /// Update current user's profile information.
  Future<Result<Profile>> updateProfile(
    String userId, {
    String? username,
    String? avatarUrl,
  }) async {
    // Validate username if provided
    if (username != null && username.trim().isEmpty) {
      return Result.failure(
        const ValidationException('Username cannot be empty'),
      );
    }

    if (username != null && username.length < 3) {
      return Result.failure(
        const ValidationException('Username must be at least 3 characters'),
      );
    }

    try {
      final updates = <String>[];
      final params = <Object?>[];

      if (username != null) {
        updates.add('username = ?');
        params.add(username);
      }

      if (avatarUrl != null) {
        updates.add('avatar_url = ?');
        params.add(avatarUrl);
      }

      if (updates.isEmpty) {
        return getProfile(userId);
      }

      params.add(userId);

      await _db.execute(
        'UPDATE profiles SET ${updates.join(', ')} WHERE id = ?',
        params,
      );

      return getProfile(userId);
    } catch (e) {
      return Result.failure(
        DatabaseException.writeFailed('profiles', e),
      );
    }
  }

  /// Search profiles by username.
  Future<Result<List<Profile>>> searchProfiles(
    String query, {
    int limit = 20,
  }) async {
    if (query.trim().isEmpty) {
      return const Result.success([]);
    }

    try {
      final rows = await _db.getAll(
        '''
        SELECT * FROM profiles
        WHERE username LIKE ?
        ORDER BY username ASC
        LIMIT ?
        ''',
        ['%$query%', limit],
      );
      return Result.success(
        rows.map((row) => Profile.fromRow(row)).toList(),
      );
    } catch (e) {
      return Result.failure(
        DatabaseException.queryFailed('searchProfiles', e),
      );
    }
  }

  /// Check if a username is available.
  Future<Result<bool>> isUsernameAvailable(String username) async {
    try {
      final rows = await _db.getAll(
        'SELECT id FROM profiles WHERE LOWER(username) = LOWER(?)',
        [username],
      );
      return Result.success(rows.isEmpty);
    } catch (e) {
      return Result.failure(
        DatabaseException.queryFailed('isUsernameAvailable', e),
      );
    }
  }

  /// Get online users from a list of user IDs.
  Future<Result<List<Profile>>> getOnlineUsers(List<String> userIds) async {
    if (userIds.isEmpty) return const Result.success([]);

    try {
      final placeholders = List.filled(userIds.length, '?').join(', ');
      final rows = await _db.getAll(
        '''
        SELECT * FROM profiles
        WHERE id IN ($placeholders) AND status = 'online'
        ''',
        userIds,
      );
      return Result.success(
        rows.map((row) => Profile.fromRow(row)).toList(),
      );
    } catch (e) {
      return Result.failure(
        DatabaseException.queryFailed('getOnlineUsers', e),
      );
    }
  }

  /// Update profile metadata.
  /// Merges with existing metadata (doesn't replace entirely).
  Future<Result<Profile>> updateMetadata(
    String userId,
    Map<String, dynamic> metadata,
  ) async {
    try {
      // Get existing profile to merge metadata
      final existingResult = await getProfile(userId);
      final existingMetadata = existingResult.valueOrNull?.metadata.data ?? {};

      // Merge existing with new metadata
      final merged = {...existingMetadata, ...metadata};
      final metadataJson = ProfileMetadata(merged).toJson();

      await _db.execute(
        'UPDATE profiles SET metadata = ? WHERE id = ?',
        [metadataJson, userId],
      );

      return getProfile(userId);
    } catch (e) {
      return Result.failure(
        DatabaseException.writeFailed('profiles', e),
      );
    }
  }

  /// Set profile metadata (replaces entirely).
  Future<Result<Profile>> setMetadata(
    String userId,
    Map<String, dynamic> metadata,
  ) async {
    try {
      final metadataJson = ProfileMetadata(metadata).toJson();

      await _db.execute(
        'UPDATE profiles SET metadata = ? WHERE id = ?',
        [metadataJson, userId],
      );

      return getProfile(userId);
    } catch (e) {
      return Result.failure(
        DatabaseException.writeFailed('profiles', e),
      );
    }
  }

  /// Remove a key from profile metadata.
  Future<Result<Profile>> removeMetadataKey(
    String userId,
    String key,
  ) async {
    try {
      final existingResult = await getProfile(userId);
      final existingMetadata = existingResult.valueOrNull?.metadata;

      if (existingMetadata == null || !existingMetadata.containsKey(key)) {
        return getProfile(userId);
      }

      final newMetadata = existingMetadata.without(key);
      final metadataJson = newMetadata.isEmpty ? null : newMetadata.toJson();

      await _db.execute(
        'UPDATE profiles SET metadata = ? WHERE id = ?',
        [metadataJson, userId],
      );

      return getProfile(userId);
    } catch (e) {
      return Result.failure(
        DatabaseException.writeFailed('profiles', e),
      );
    }
  }
}
