import 'package:powersync/powersync.dart';

/// PowerSync schema definition matching Supabase tables.
/// This schema defines the local SQLite structure for offline-first sync.
///
/// Note: Some columns (status, send_attempts, error_message) are local-only
/// and not synced to Supabase. They are used for optimistic UI and retry logic.
const schema = Schema([
  // PROFILES: User information synced from auth.users
  Table('profiles', [
    Column.text('username'),
    Column.text('avatar_url'),
    Column.text('status'), // 'online', 'offline', 'away'
    Column.text('last_seen_at'),
    Column.text('metadata'), // JSON string: {badge, avatar_frame, custom data}
    Column.text('created_at'),
  ]),

  // CHANNELS: Chat rooms (direct, group, public)
  Table(
    'channels',
    [
      Column.text('type'), // 'direct', 'group', 'public'
      Column.text('slug'), // URL-friendly unique identifier
      Column.text('created_by'),
      Column.text('metadata'), // JSON string: {name, description, image_url}
      Column.text('last_message_at'),
      Column.text('created_at'),
    ],
    indexes: [
      Index('channels_by_last_message', [
        IndexedColumn('last_message_at', ascending: false),
      ]),
      Index('channels_by_type', [IndexedColumn('type')]),
    ],
  ),

  // CHANNEL_MEMBERS: Many-to-many relationship between channels and users
  Table(
    'channel_members',
    [
      Column.text('channel_id'),
      Column.text('user_id'),
      Column.text('role'), // 'admin', 'moderator', 'member'
      Column.text('last_read_at'),
      Column.text('joined_at'),
    ],
    indexes: [
      Index('members_by_user', [IndexedColumn('user_id')]),
      Index('members_by_channel', [IndexedColumn('channel_id')]),
      Index('members_by_channel_user', [
        IndexedColumn('channel_id'),
        IndexedColumn('user_id'),
      ]),
    ],
  ),

  // MESSAGES: Chat message history
  Table(
    'messages',
    [
      Column.text('channel_id'),
      Column.text('user_id'),
      Column.text('content'),
      Column.text('type'), // 'text', 'image', 'video', 'file', 'system'
      Column.text('status'), // 'pending', 'sending', 'sent', 'delivered', 'read', 'failed'
      Column.text('metadata'), // JSON string: {file_url, dimensions, etc}
      Column.text('parent_id'), // For thread/reply support
      Column.integer('reply_count'),
      Column.text('created_at'),
      Column.text('updated_at'),
      // Local-only columns for retry logic (not synced to Supabase)
      Column.integer('send_attempts'),
      Column.text('error_message'),
    ],
    indexes: [
      // Primary index for fetching messages in a channel ordered by time
      Index('messages_by_channel', [
        IndexedColumn('channel_id'),
        IndexedColumn('created_at', ascending: false),
      ]),
      // Index for thread queries
      Index('messages_by_parent', [IndexedColumn('parent_id')]),
      // Index for finding failed messages to retry
      Index('messages_by_status', [IndexedColumn('status')]),
    ],
  ),

  // MESSAGE_READS: Individual read receipts per message
  // channel_id is denormalized for PowerSync sync filtering
  Table(
    'message_reads',
    [
      Column.text('channel_id'), // Denormalized for sync
      Column.text('message_id'),
      Column.text('user_id'),
      Column.text('read_at'),
    ],
    indexes: [
      // Get all read receipts in a channel (for sync)
      Index('reads_by_channel', [IndexedColumn('channel_id')]),
      // Get all readers of a message
      Index('reads_by_message', [IndexedColumn('message_id')]),
      // Get all messages read by a user
      Index('reads_by_user', [IndexedColumn('user_id')]),
      // Unique constraint simulation
      Index('reads_by_message_user', [
        IndexedColumn('message_id'),
        IndexedColumn('user_id'),
      ]),
    ],
  ),

  // REACTIONS: Emoji reactions on messages
  // channel_id is denormalized for PowerSync sync filtering
  Table(
    'reactions',
    [
      Column.text('channel_id'), // Denormalized for sync
      Column.text('message_id'),
      Column.text('user_id'),
      Column.text('emoji'), // Unicode emoji or custom emoji code
      Column.text('created_at'),
    ],
    indexes: [
      // Get all reactions in a channel (for sync)
      Index('reactions_by_channel', [IndexedColumn('channel_id')]),
      // Get all reactions on a message
      Index('reactions_by_message', [IndexedColumn('message_id')]),
      // Get reactions by user
      Index('reactions_by_user', [IndexedColumn('user_id')]),
      // Unique constraint simulation (one reaction type per user per message)
      Index('reactions_by_message_user_emoji', [
        IndexedColumn('message_id'),
        IndexedColumn('user_id'),
        IndexedColumn('emoji'),
      ]),
    ],
  ),

  // DEVICE_TOKENS: Push notification tokens for each device
  Table(
    'device_tokens',
    [
      Column.text('user_id'),
      Column.text('token'),
      Column.text('platform'), // 'ios', 'android', 'web'
      Column.text('device_id'), // Unique device identifier
      Column.text('created_at'),
      Column.text('updated_at'),
    ],
    indexes: [
      Index('tokens_by_user', [IndexedColumn('user_id')]),
      Index('tokens_by_token', [IndexedColumn('token')]),
    ],
  ),

  // NOTIFICATION_SETTINGS: Per-user notification preferences
  Table(
    'notification_settings',
    [
      Column.text('user_id'),
      Column.text('channel_id'), // null for global settings
      Column.integer('muted'), // 0 or 1
      Column.text('muted_until'), // ISO timestamp, null for indefinite
      Column.integer('mentions_only'), // 0 or 1
      Column.text('updated_at'),
    ],
    indexes: [
      Index('settings_by_user', [IndexedColumn('user_id')]),
      Index('settings_by_user_channel', [
        IndexedColumn('user_id'),
        IndexedColumn('channel_id'),
      ]),
    ],
  ),

  // USER_BLOCKS: User blocking relationships
  Table(
    'user_blocks',
    [
      Column.text('blocker_id'), // User who blocked
      Column.text('blocked_id'), // User who is blocked
      Column.text('created_at'),
    ],
    indexes: [
      // Get all users blocked by a user
      Index('blocks_by_blocker', [IndexedColumn('blocker_id')]),
      // Get all users who blocked a user
      Index('blocks_by_blocked', [IndexedColumn('blocked_id')]),
      // Unique constraint simulation
      Index('blocks_by_blocker_blocked', [
        IndexedColumn('blocker_id'),
        IndexedColumn('blocked_id'),
      ]),
    ],
  ),
]);
