import 'package:flutter/material.dart';
import 'package:supabase_chat_sdk/supabase_chat_sdk.dart';
import '../../theme/chat_theme.dart';
import '../user_avatar/user_avatar.dart';

/// A list tile for displaying a chat channel.
class ChatChannelListTile extends StatelessWidget {
  /// The channel to display.
  final Channel channel;

  /// The last message in the channel.
  final Message? lastMessage;

  /// Unread message count.
  final int unreadCount;

  /// Called when the tile is tapped.
  final VoidCallback? onTap;

  /// Called when the tile is long pressed.
  final VoidCallback? onLongPress;

  /// Profile of the other user (for direct channels).
  final Profile? otherUser;

  const ChatChannelListTile({
    super.key,
    required this.channel,
    this.lastMessage,
    this.unreadCount = 0,
    this.onTap,
    this.onLongPress,
    this.otherUser,
  });

  @override
  Widget build(BuildContext context) {
    final theme = ChatTheme.of(context);
    final isDirect = channel.type == ChannelType.direct;

    return ListTile(
      onTap: onTap,
      onLongPress: onLongPress,
      leading: ChatUserAvatar(
        profile: otherUser,
        imageUrl: isDirect ? otherUser?.avatarUrl : channel.metadata.imageUrl,
        showOnlineStatus: isDirect,
      ),
      title: Text(
        _getChannelName(),
        style: theme.channelTitleStyle ??
            TextStyle(
              fontWeight: unreadCount > 0 ? FontWeight.bold : FontWeight.normal,
            ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: lastMessage != null
          ? Text(
              _getLastMessagePreview(),
              style: theme.channelSubtitleStyle ??
                  TextStyle(
                    color: theme.colors.timestamp,
                    fontWeight: unreadCount > 0 ? FontWeight.w500 : FontWeight.normal,
                  ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            )
          : null,
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (lastMessage != null)
            Text(
              _formatTime(lastMessage!.createdAt),
              style: theme.timestampStyle ??
                  TextStyle(
                    fontSize: 12,
                    color: theme.colors.timestamp,
                  ),
            ),
          if (unreadCount > 0) ...[
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: theme.colors.unreadBadge,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                unreadCount > 99 ? '99+' : unreadCount.toString(),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  String _getChannelName() {
    if (channel.type == ChannelType.direct && otherUser != null) {
      return otherUser!.username ?? 'Unknown';
    }
    return channel.metadata.name ?? 'Unnamed Channel';
  }

  String _getLastMessagePreview() {
    if (lastMessage == null) return '';

    switch (lastMessage!.type) {
      case MessageType.image:
        return '📷 Photo';
      case MessageType.video:
        return '🎥 Video';
      case MessageType.file:
        return '📎 File';
      case MessageType.system:
        return lastMessage!.content ?? '';
      default:
        return lastMessage!.content ?? '';
    }
  }

  String _formatTime(DateTime dateTime) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final messageDate = DateTime(dateTime.year, dateTime.month, dateTime.day);

    if (messageDate == today) {
      return '${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';
    } else if (messageDate == today.subtract(const Duration(days: 1))) {
      return 'Yesterday';
    } else {
      return '${dateTime.day}/${dateTime.month}';
    }
  }
}
