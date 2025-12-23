import 'package:powersync/powersync.dart';
import 'package:uuid/uuid.dart';

import '../core/exceptions.dart';
import '../core/result.dart';
import '../models/channel.dart';
import '../models/channel_member.dart';

/// Repository for channel-related database operations.
/// All operations are performed on the local PowerSync database (offline-first).
class ChannelRepository {
  final PowerSyncDatabase _db;
  final String Function() _getCurrentUserId;
  final _uuid = const Uuid();

  ChannelRepository(this._db, this._getCurrentUserId);

  /// Watch all channels the current user is a member of, ordered by last message.
  Stream<List<Channel>> watchChannels() {
    return _db
        .watch(
          '''
          SELECT c.* FROM channels c
          INNER JOIN channel_members cm ON cm.channel_id = c.id
          WHERE cm.user_id = ?
          ORDER BY c.last_message_at DESC NULLS LAST
          ''',
          parameters: [_getCurrentUserId()],
        )
        .map((rows) => rows.map((row) => Channel.fromRow(row)).toList());
  }

  /// Get a single channel by ID.
  Future<Result<Channel>> getChannel(String channelId) async {
    try {
      final rows = await _db.getAll(
        'SELECT * FROM channels WHERE id = ?',
        [channelId],
      );
      if (rows.isEmpty) {
        return Result.failure(NotFoundException.channel(channelId));
      }
      return Result.success(Channel.fromRow(rows.first));
    } catch (e) {
      return Result.failure(
        DatabaseException.queryFailed('getChannel', e),
      );
    }
  }

  /// Get channel by slug.
  Future<Result<Channel>> getChannelBySlug(String slug) async {
    try {
      final rows = await _db.getAll(
        'SELECT * FROM channels WHERE slug = ?',
        [slug],
      );
      if (rows.isEmpty) {
        return Result.failure(NotFoundException('Channel', resourceId: slug));
      }
      return Result.success(Channel.fromRow(rows.first));
    } catch (e) {
      return Result.failure(
        DatabaseException.queryFailed('getChannelBySlug', e),
      );
    }
  }

  /// Get or create a direct message channel between current user and another user.
  /// Returns the existing channel if one exists, otherwise creates a new one.
  Future<Result<Channel>> getOrCreateDirectChannel(String otherUserId) async {
    final currentUserId = _getCurrentUserId();

    // Validate that user is not creating a channel with themselves
    if (otherUserId == currentUserId) {
      return Result.failure(
        const ValidationException('Cannot create direct channel with yourself'),
      );
    }

    // Create deterministic slug for direct channels (sorted user IDs)
    final sortedIds = [currentUserId, otherUserId]..sort();
    final slug = 'direct_${sortedIds[0]}_${sortedIds[1]}';

    try {
      // Check if channel already exists
      final existingResult = await getChannelBySlug(slug);
      if (existingResult.isSuccess) {
        return existingResult;
      }

      // Create new direct channel
      final channelId = _uuid.v4();
      final now = DateTime.now().toUtc().toIso8601String();

      await _db.execute(
        '''
        INSERT INTO channels (id, type, slug, created_by, metadata, created_at)
        VALUES (?, ?, ?, ?, ?, ?)
        ''',
        [channelId, 'direct', slug, currentUserId, '{}', now],
      );

      // Add both users as members
      await _addMemberInternal(channelId, currentUserId, MemberRole.member);
      await _addMemberInternal(channelId, otherUserId, MemberRole.member);

      return getChannel(channelId);
    } catch (e) {
      return Result.failure(
        DatabaseException.writeFailed('channels', e),
      );
    }
  }

  /// Create a new group or public channel.
  Future<Result<Channel>> createChannel({
    required ChannelType type,
    required List<String> memberIds,
    String? name,
    String? description,
    String? imageUrl,
  }) async {
    // Validate channel type
    if (type == ChannelType.direct) {
      return Result.failure(
        const ValidationException('Use getOrCreateDirectChannel for direct channels'),
      );
    }

    // Validate group channel has a name
    if (type == ChannelType.group && (name == null || name.trim().isEmpty)) {
      return Result.failure(
        const ValidationException('Group channels require a name'),
      );
    }

    // Validate member count for group channels
    if (type == ChannelType.group && memberIds.isEmpty) {
      return Result.failure(
        const ValidationException('Group channels require at least one other member'),
      );
    }

    try {
      final currentUserId = _getCurrentUserId();
      final channelId = _uuid.v4();
      final now = DateTime.now().toUtc().toIso8601String();

      final metadata = ChannelMetadata(
        name: name,
        description: description,
        imageUrl: imageUrl,
      );

      await _db.execute(
        '''
        INSERT INTO channels (id, type, slug, created_by, metadata, created_at)
        VALUES (?, ?, ?, ?, ?, ?)
        ''',
        [channelId, type.name, null, currentUserId, metadata.toJson(), now],
      );

      // Add creator as admin
      await _addMemberInternal(channelId, currentUserId, MemberRole.admin);

      // Add other members
      for (final memberId in memberIds) {
        if (memberId != currentUserId) {
          await _addMemberInternal(channelId, memberId, MemberRole.member);
        }
      }

      return getChannel(channelId);
    } catch (e) {
      return Result.failure(
        DatabaseException.writeFailed('channels', e),
      );
    }
  }

  /// Add a member to a channel (internal, no permission check).
  Future<void> _addMemberInternal(
    String channelId,
    String userId,
    MemberRole role,
  ) async {
    final memberId = _uuid.v4();
    final now = DateTime.now().toUtc().toIso8601String();

    await _db.execute(
      '''
      INSERT INTO channel_members (id, channel_id, user_id, role, joined_at)
      VALUES (?, ?, ?, ?, ?)
      ''',
      [memberId, channelId, userId, role.name, now],
    );
  }

  /// Add a member to a channel (with permission check).
  Future<Result<ChannelMember>> addMember(
    String channelId,
    String userId,
    MemberRole role,
  ) async {
    try {
      final currentUserId = _getCurrentUserId();

      // Check if current user is admin or moderator
      final currentMember = await _getMember(channelId, currentUserId);
      if (currentMember == null) {
        return Result.failure(PermissionException.notMember());
      }

      if (!currentMember.canManageMembers) {
        return Result.failure(
          const PermissionException('Only admins and moderators can add members'),
        );
      }

      // Check if user is already a member
      final existingMember = await _getMember(channelId, userId);
      if (existingMember != null) {
        return Result.failure(
          const ValidationException('User is already a member of this channel'),
        );
      }

      final memberId = _uuid.v4();
      final now = DateTime.now().toUtc().toIso8601String();

      await _db.execute(
        '''
        INSERT INTO channel_members (id, channel_id, user_id, role, joined_at)
        VALUES (?, ?, ?, ?, ?)
        ''',
        [memberId, channelId, userId, role.name, now],
      );

      final newMember = await _getMember(channelId, userId);
      return Result.success(newMember!);
    } catch (e) {
      return Result.failure(
        DatabaseException.writeFailed('channel_members', e),
      );
    }
  }

  /// Update a member's role in a channel.
  Future<Result<ChannelMember>> updateMemberRole(
    String channelId,
    String userId,
    MemberRole newRole,
  ) async {
    try {
      final currentUserId = _getCurrentUserId();

      // Check if current user is admin
      final currentMember = await _getMember(channelId, currentUserId);
      if (currentMember == null) {
        return Result.failure(PermissionException.notMember());
      }

      if (!currentMember.isAdmin) {
        return Result.failure(
          const PermissionException('Only admins can change member roles'),
        );
      }

      // Cannot change own role (prevents admin from demoting themselves)
      if (userId == currentUserId) {
        return Result.failure(
          const ValidationException('Cannot change your own role'),
        );
      }

      // Check if target user is a member
      final targetMember = await _getMember(channelId, userId);
      if (targetMember == null) {
        return Result.failure(
          const ValidationException('User is not a member of this channel'),
        );
      }

      await _db.execute(
        'UPDATE channel_members SET role = ? WHERE channel_id = ? AND user_id = ?',
        [newRole.name, channelId, userId],
      );

      final updated = await _getMember(channelId, userId);
      return Result.success(updated!);
    } catch (e) {
      return Result.failure(
        DatabaseException.writeFailed('channel_members', e),
      );
    }
  }

  /// Transfer channel ownership to another member.
  Future<Result<bool>> transferOwnership(
    String channelId,
    String newOwnerId,
  ) async {
    try {
      final currentUserId = _getCurrentUserId();

      // Check if current user is admin
      final currentMember = await _getMember(channelId, currentUserId);
      if (currentMember == null) {
        return Result.failure(PermissionException.notMember());
      }

      if (!currentMember.isAdmin) {
        return Result.failure(
          const PermissionException('Only admins can transfer ownership'),
        );
      }

      // Check if new owner is a member
      final newOwner = await _getMember(channelId, newOwnerId);
      if (newOwner == null) {
        return Result.failure(
          const ValidationException('User is not a member of this channel'),
        );
      }

      // Make new owner admin
      await _db.execute(
        'UPDATE channel_members SET role = ? WHERE channel_id = ? AND user_id = ?',
        [MemberRole.admin.name, channelId, newOwnerId],
      );

      // Demote current user to member
      await _db.execute(
        'UPDATE channel_members SET role = ? WHERE channel_id = ? AND user_id = ?',
        [MemberRole.member.name, channelId, currentUserId],
      );

      return const Result.success(true);
    } catch (e) {
      return Result.failure(
        DatabaseException.writeFailed('channel_members', e),
      );
    }
  }

  /// Remove a member from a channel.
  Future<Result<bool>> removeMember(String channelId, String userId) async {
    try {
      final currentUserId = _getCurrentUserId();

      // Check if current user is admin or moderator
      final currentMember = await _getMember(channelId, currentUserId);
      if (currentMember == null) {
        return Result.failure(PermissionException.notMember());
      }

      // Users can remove themselves, admins/mods can remove others
      if (userId != currentUserId && !currentMember.canManageMembers) {
        return Result.failure(
          const PermissionException('Only admins and moderators can remove other members'),
        );
      }

      await _db.execute(
        'DELETE FROM channel_members WHERE channel_id = ? AND user_id = ?',
        [channelId, userId],
      );

      return const Result.success(true);
    } catch (e) {
      return Result.failure(
        DatabaseException.writeFailed('channel_members', e),
      );
    }
  }

  /// Get a member record.
  Future<ChannelMember?> _getMember(String channelId, String userId) async {
    final rows = await _db.getAll(
      'SELECT * FROM channel_members WHERE channel_id = ? AND user_id = ?',
      [channelId, userId],
    );
    if (rows.isEmpty) return null;
    return ChannelMember.fromRow(rows.first);
  }

  /// Watch members of a channel.
  Stream<List<ChannelMember>> watchMembers(String channelId) {
    return _db
        .watch(
          'SELECT * FROM channel_members WHERE channel_id = ?',
          parameters: [channelId],
        )
        .map((rows) => rows.map((row) => ChannelMember.fromRow(row)).toList());
  }

  /// Get all members of a channel.
  Future<Result<List<ChannelMember>>> getMembers(String channelId) async {
    try {
      final rows = await _db.getAll(
        'SELECT * FROM channel_members WHERE channel_id = ?',
        [channelId],
      );
      return Result.success(
        rows.map((row) => ChannelMember.fromRow(row)).toList(),
      );
    } catch (e) {
      return Result.failure(
        DatabaseException.queryFailed('getMembers', e),
      );
    }
  }

  /// Update the last_read_at timestamp for the current user in a channel.
  Future<Result<void>> updateLastRead(String channelId) async {
    try {
      final currentUserId = _getCurrentUserId();
      final now = DateTime.now().toUtc().toIso8601String();

      await _db.execute(
        '''
        UPDATE channel_members
        SET last_read_at = ?
        WHERE channel_id = ? AND user_id = ?
        ''',
        [now, channelId, currentUserId],
      );

      return const Result.success(null);
    } catch (e) {
      return Result.failure(
        DatabaseException.writeFailed('channel_members', e),
      );
    }
  }

  /// Get unread count for a channel (messages after last_read_at).
  Future<Result<int>> getUnreadCount(String channelId) async {
    try {
      final currentUserId = _getCurrentUserId();

      final result = await _db.getAll(
        '''
        SELECT COUNT(*) as count FROM messages m
        INNER JOIN channel_members cm ON cm.channel_id = m.channel_id
        WHERE m.channel_id = ?
          AND cm.user_id = ?
          AND m.user_id != ?
          AND (cm.last_read_at IS NULL OR m.created_at > cm.last_read_at)
        ''',
        [channelId, currentUserId, currentUserId],
      );

      return Result.success((result.first['count'] as int?) ?? 0);
    } catch (e) {
      return Result.failure(
        DatabaseException.queryFailed('getUnreadCount', e),
      );
    }
  }

  /// Leave a channel (remove membership).
  Future<Result<bool>> leaveChannel(String channelId) async {
    try {
      final currentUserId = _getCurrentUserId();

      // Check if user is a member
      final member = await _getMember(channelId, currentUserId);
      if (member == null) {
        return Result.failure(PermissionException.notMember());
      }

      // Check if user is the only admin in a group channel
      final channel = await getChannel(channelId);
      if (channel.isSuccess && channel.valueOrNull?.type == ChannelType.group) {
        if (member.isAdmin) {
          final members = await getMembers(channelId);
          if (members.isSuccess) {
            final adminCount = members.valueOrNull!
                .where((m) => m.role == MemberRole.admin)
                .length;
            if (adminCount <= 1) {
              return Result.failure(
                const ValidationException(
                  'Cannot leave channel: You are the only admin. Transfer ownership first.',
                ),
              );
            }
          }
        }
      }

      await _db.execute(
        'DELETE FROM channel_members WHERE channel_id = ? AND user_id = ?',
        [channelId, currentUserId],
      );

      return const Result.success(true);
    } catch (e) {
      return Result.failure(
        DatabaseException.writeFailed('channel_members', e),
      );
    }
  }

  /// Update channel metadata (name, description, imageUrl).
  Future<Result<Channel>> updateChannel(
    String channelId, {
    String? name,
    String? description,
    String? imageUrl,
  }) async {
    try {
      final currentUserId = _getCurrentUserId();

      // Check if user is admin or moderator
      final member = await _getMember(channelId, currentUserId);
      if (member == null) {
        return Result.failure(PermissionException.notMember());
      }

      if (!member.canManageMembers) {
        return Result.failure(
          const PermissionException('Only admins and moderators can update channel'),
        );
      }

      // Get current channel
      final channelResult = await getChannel(channelId);
      if (channelResult.isFailure) return channelResult;

      final channel = channelResult.valueOrNull!;
      final newMetadata = channel.metadata.copyWith(
        name: name,
        description: description,
        imageUrl: imageUrl,
      );

      await _db.execute(
        'UPDATE channels SET metadata = ? WHERE id = ?',
        [newMetadata.toJson(), channelId],
      );

      return getChannel(channelId);
    } catch (e) {
      return Result.failure(
        DatabaseException.writeFailed('channels', e),
      );
    }
  }

  /// Delete a channel (only admin can delete).
  Future<Result<bool>> deleteChannel(String channelId) async {
    try {
      final currentUserId = _getCurrentUserId();

      // Check if user is admin
      final member = await _getMember(channelId, currentUserId);
      if (member == null) {
        return Result.failure(PermissionException.notMember());
      }

      if (!member.isAdmin) {
        return Result.failure(
          const PermissionException('Only admins can delete a channel'),
        );
      }

      // Delete all messages in the channel
      await _db.execute(
        'DELETE FROM messages WHERE channel_id = ?',
        [channelId],
      );

      // Delete all members
      await _db.execute(
        'DELETE FROM channel_members WHERE channel_id = ?',
        [channelId],
      );

      // Delete the channel
      await _db.execute(
        'DELETE FROM channels WHERE id = ?',
        [channelId],
      );

      return const Result.success(true);
    } catch (e) {
      return Result.failure(
        DatabaseException.writeFailed('channels', e),
      );
    }
  }

  /// Check if current user is a member of a channel.
  Future<bool> isMember(String channelId) async {
    final member = await _getMember(channelId, _getCurrentUserId());
    return member != null;
  }

  /// Get the current user's membership in a channel.
  Future<Result<ChannelMember>> getCurrentMembership(String channelId) async {
    try {
      final member = await _getMember(channelId, _getCurrentUserId());
      if (member == null) {
        return Result.failure(PermissionException.notMember());
      }
      return Result.success(member);
    } catch (e) {
      return Result.failure(
        DatabaseException.queryFailed('getCurrentMembership', e),
      );
    }
  }
}
