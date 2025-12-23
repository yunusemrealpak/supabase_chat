import 'package:powersync/powersync.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../core/exceptions.dart';
import '../core/result.dart';

/// Platform types for push notifications.
enum PushPlatform {
  ios,
  android,
  web;

  static PushPlatform fromString(String value) {
    return PushPlatform.values.firstWhere(
      (e) => e.name == value,
      orElse: () => PushPlatform.android,
    );
  }
}

/// Represents a device token for push notifications.
class DeviceToken {
  final String id;
  final String userId;
  final String token;
  final PushPlatform platform;
  final String deviceId;
  final DateTime createdAt;
  final DateTime updatedAt;

  const DeviceToken({
    required this.id,
    required this.userId,
    required this.token,
    required this.platform,
    required this.deviceId,
    required this.createdAt,
    required this.updatedAt,
  });

  factory DeviceToken.fromRow(Map<String, dynamic> row) {
    return DeviceToken(
      id: row['id'] as String,
      userId: row['user_id'] as String,
      token: row['token'] as String,
      platform: PushPlatform.fromString(row['platform'] as String? ?? 'android'),
      deviceId: row['device_id'] as String,
      createdAt: DateTime.tryParse(row['created_at'] as String? ?? '') ?? DateTime.now(),
      updatedAt: DateTime.tryParse(row['updated_at'] as String? ?? '') ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toRow() {
    return {
      'id': id,
      'user_id': userId,
      'token': token,
      'platform': platform.name,
      'device_id': deviceId,
      'created_at': createdAt.toUtc().toIso8601String(),
      'updated_at': updatedAt.toUtc().toIso8601String(),
    };
  }
}

/// Notification settings for a user or channel.
class NotificationSettings {
  final String id;
  final String userId;
  final String? channelId;
  final bool muted;
  final DateTime? mutedUntil;
  final bool mentionsOnly;
  final DateTime updatedAt;

  const NotificationSettings({
    required this.id,
    required this.userId,
    this.channelId,
    this.muted = false,
    this.mutedUntil,
    this.mentionsOnly = false,
    required this.updatedAt,
  });

  factory NotificationSettings.fromRow(Map<String, dynamic> row) {
    return NotificationSettings(
      id: row['id'] as String,
      userId: row['user_id'] as String,
      channelId: row['channel_id'] as String?,
      muted: (row['muted'] as int?) == 1,
      mutedUntil: row['muted_until'] != null
          ? DateTime.tryParse(row['muted_until'] as String)
          : null,
      mentionsOnly: (row['mentions_only'] as int?) == 1,
      updatedAt: DateTime.tryParse(row['updated_at'] as String? ?? '') ?? DateTime.now(),
    );
  }

  /// Check if notifications are currently muted.
  bool get isCurrentlyMuted {
    if (!muted) return false;
    if (mutedUntil == null) return true;
    return DateTime.now().isBefore(mutedUntil!);
  }

  /// Check if notifications should be shown.
  bool shouldNotify({bool isMention = false}) {
    if (isCurrentlyMuted) return false;
    if (mentionsOnly && !isMention) return false;
    return true;
  }
}

/// Service for managing push notification tokens and settings.
///
/// Note: This service manages device tokens and notification settings.
/// Actual push notification sending should be implemented via Supabase
/// Edge Functions or a backend service that listens to new messages.
class PushNotificationService {
  final PowerSyncDatabase _db;
  final SupabaseClient _supabase;
  final String Function() _getCurrentUserId;
  final _uuid = const Uuid();

  PushNotificationService(
    this._db,
    this._supabase,
    this._getCurrentUserId,
  );

  // ==================== DEVICE TOKEN MANAGEMENT ====================

  /// Register a device token for push notifications.
  /// If a token already exists for this device, it will be updated.
  Future<Result<DeviceToken>> registerToken({
    required String token,
    required PushPlatform platform,
    required String deviceId,
  }) async {
    if (token.isEmpty) {
      return Result.failure(
        const ValidationException('Token cannot be empty'),
      );
    }

    try {
      final userId = _getCurrentUserId();
      final now = DateTime.now().toUtc().toIso8601String();

      // Check if token already exists for this device
      final existing = await _db.getAll(
        'SELECT * FROM device_tokens WHERE user_id = ? AND device_id = ?',
        [userId, deviceId],
      );

      String id;
      if (existing.isNotEmpty) {
        // Update existing token
        id = existing.first['id'] as String;
        await _db.execute(
          '''
          UPDATE device_tokens
          SET token = ?, platform = ?, updated_at = ?
          WHERE id = ?
          ''',
          [token, platform.name, now, id],
        );
      } else {
        // Create new token
        id = _uuid.v4();
        await _db.execute(
          '''
          INSERT INTO device_tokens (id, user_id, token, platform, device_id, created_at, updated_at)
          VALUES (?, ?, ?, ?, ?, ?, ?)
          ''',
          [id, userId, token, platform.name, deviceId, now, now],
        );
      }

      final result = await _db.getAll(
        'SELECT * FROM device_tokens WHERE id = ?',
        [id],
      );

      return Result.success(DeviceToken.fromRow(result.first));
    } catch (e) {
      return Result.failure(
        DatabaseException.writeFailed('device_tokens', e),
      );
    }
  }

  /// Unregister a device token.
  Future<Result<bool>> unregisterToken(String deviceId) async {
    try {
      final userId = _getCurrentUserId();

      await _db.execute(
        'DELETE FROM device_tokens WHERE user_id = ? AND device_id = ?',
        [userId, deviceId],
      );

      return const Result.success(true);
    } catch (e) {
      return Result.failure(
        DatabaseException.writeFailed('device_tokens', e),
      );
    }
  }

  /// Unregister all tokens for the current user.
  Future<Result<int>> unregisterAllTokens() async {
    try {
      final userId = _getCurrentUserId();

      final countResult = await _db.getAll(
        'SELECT COUNT(*) as count FROM device_tokens WHERE user_id = ?',
        [userId],
      );
      final count = (countResult.first['count'] as int?) ?? 0;

      await _db.execute(
        'DELETE FROM device_tokens WHERE user_id = ?',
        [userId],
      );

      return Result.success(count);
    } catch (e) {
      return Result.failure(
        DatabaseException.writeFailed('device_tokens', e),
      );
    }
  }

  /// Get all registered tokens for the current user.
  Future<Result<List<DeviceToken>>> getMyTokens() async {
    try {
      final userId = _getCurrentUserId();

      final rows = await _db.getAll(
        'SELECT * FROM device_tokens WHERE user_id = ?',
        [userId],
      );

      return Result.success(
        rows.map((row) => DeviceToken.fromRow(row)).toList(),
      );
    } catch (e) {
      return Result.failure(
        DatabaseException.queryFailed('getMyTokens', e),
      );
    }
  }

  // ==================== NOTIFICATION SETTINGS ====================

  /// Get global notification settings for the current user.
  Future<Result<NotificationSettings?>> getGlobalSettings() async {
    try {
      final userId = _getCurrentUserId();

      final rows = await _db.getAll(
        'SELECT * FROM notification_settings WHERE user_id = ? AND channel_id IS NULL',
        [userId],
      );

      if (rows.isEmpty) return const Result.success(null);
      return Result.success(NotificationSettings.fromRow(rows.first));
    } catch (e) {
      return Result.failure(
        DatabaseException.queryFailed('getGlobalSettings', e),
      );
    }
  }

  /// Get notification settings for a specific channel.
  Future<Result<NotificationSettings?>> getChannelSettings(String channelId) async {
    try {
      final userId = _getCurrentUserId();

      final rows = await _db.getAll(
        'SELECT * FROM notification_settings WHERE user_id = ? AND channel_id = ?',
        [userId, channelId],
      );

      if (rows.isEmpty) return const Result.success(null);
      return Result.success(NotificationSettings.fromRow(rows.first));
    } catch (e) {
      return Result.failure(
        DatabaseException.queryFailed('getChannelSettings', e),
      );
    }
  }

  /// Mute notifications globally or for a specific channel.
  Future<Result<NotificationSettings>> mute({
    String? channelId,
    Duration? duration,
  }) async {
    return _updateSettings(
      channelId: channelId,
      muted: true,
      mutedUntil: duration != null ? DateTime.now().add(duration) : null,
    );
  }

  /// Unmute notifications globally or for a specific channel.
  Future<Result<NotificationSettings>> unmute({String? channelId}) async {
    return _updateSettings(
      channelId: channelId,
      muted: false,
      mutedUntil: null,
    );
  }

  /// Set mentions-only mode for a channel.
  Future<Result<NotificationSettings>> setMentionsOnly({
    String? channelId,
    required bool enabled,
  }) async {
    return _updateSettings(
      channelId: channelId,
      mentionsOnly: enabled,
    );
  }

  /// Update notification settings.
  Future<Result<NotificationSettings>> _updateSettings({
    String? channelId,
    bool? muted,
    DateTime? mutedUntil,
    bool? mentionsOnly,
  }) async {
    try {
      final userId = _getCurrentUserId();
      final now = DateTime.now().toUtc().toIso8601String();

      // Check for existing settings
      final existing = channelId != null
          ? await _db.getAll(
              'SELECT * FROM notification_settings WHERE user_id = ? AND channel_id = ?',
              [userId, channelId],
            )
          : await _db.getAll(
              'SELECT * FROM notification_settings WHERE user_id = ? AND channel_id IS NULL',
              [userId],
            );

      String id;
      if (existing.isNotEmpty) {
        id = existing.first['id'] as String;
        final updates = <String>[];
        final params = <Object?>[];

        if (muted != null) {
          updates.add('muted = ?');
          params.add(muted ? 1 : 0);
        }

        updates.add('muted_until = ?');
        params.add(mutedUntil?.toUtc().toIso8601String());

        if (mentionsOnly != null) {
          updates.add('mentions_only = ?');
          params.add(mentionsOnly ? 1 : 0);
        }

        updates.add('updated_at = ?');
        params.add(now);
        params.add(id);

        await _db.execute(
          'UPDATE notification_settings SET ${updates.join(', ')} WHERE id = ?',
          params,
        );
      } else {
        id = _uuid.v4();
        await _db.execute(
          '''
          INSERT INTO notification_settings (id, user_id, channel_id, muted, muted_until, mentions_only, updated_at)
          VALUES (?, ?, ?, ?, ?, ?, ?)
          ''',
          [
            id,
            userId,
            channelId,
            (muted ?? false) ? 1 : 0,
            mutedUntil?.toUtc().toIso8601String(),
            (mentionsOnly ?? false) ? 1 : 0,
            now,
          ],
        );
      }

      final result = await _db.getAll(
        'SELECT * FROM notification_settings WHERE id = ?',
        [id],
      );

      return Result.success(NotificationSettings.fromRow(result.first));
    } catch (e) {
      return Result.failure(
        DatabaseException.writeFailed('notification_settings', e),
      );
    }
  }

  /// Check if notifications should be shown for a message.
  Future<bool> shouldNotify({
    required String channelId,
    bool isMention = false,
  }) async {
    // Check channel-specific settings first
    final channelSettings = await getChannelSettings(channelId);
    if (channelSettings.isSuccess && channelSettings.valueOrNull != null) {
      return channelSettings.valueOrNull!.shouldNotify(isMention: isMention);
    }

    // Fall back to global settings
    final globalSettings = await getGlobalSettings();
    if (globalSettings.isSuccess && globalSettings.valueOrNull != null) {
      return globalSettings.valueOrNull!.shouldNotify(isMention: isMention);
    }

    // Default: show notifications
    return true;
  }

  /// Get all muted channels.
  Future<Result<List<String>>> getMutedChannels() async {
    try {
      final userId = _getCurrentUserId();
      final now = DateTime.now().toUtc().toIso8601String();

      final rows = await _db.getAll(
        '''
        SELECT channel_id FROM notification_settings
        WHERE user_id = ?
          AND channel_id IS NOT NULL
          AND muted = 1
          AND (muted_until IS NULL OR muted_until > ?)
        ''',
        [userId, now],
      );

      return Result.success(
        rows.map((row) => row['channel_id'] as String).toList(),
      );
    } catch (e) {
      return Result.failure(
        DatabaseException.queryFailed('getMutedChannels', e),
      );
    }
  }
}
