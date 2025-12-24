import 'package:flutter/material.dart';
import 'package:supabase_chat_sdk/supabase_chat_sdk.dart';
import '../../theme/chat_theme.dart';
import '../user_avatar/user_avatar.dart';
import '../badges/unread_badge.dart';
import '../typing_indicator/typing_indicator.dart';

class ChatChannelListTileEnhanced extends StatelessWidget {
  final Channel channel;
  final Profile? otherUserProfile;
  final Message? lastMessage;
  final int unreadCount;
  final List<String> typingUsers;
  final bool isPinned;
  final bool isMuted;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final VoidCallback? onDelete;
  final VoidCallback? onMuteToggle;
  final VoidCallback? onPinToggle;

  const ChatChannelListTileEnhanced({
    super.key,
    required this.channel,
    this.otherUserProfile,
    this.lastMessage,
    this.unreadCount = 0,
    this.typingUsers = const [],
    this.isPinned = false,
    this.isMuted = false,
    this.onTap,
    this.onLongPress,
    this.onDelete,
    this.onMuteToggle,
    this.onPinToggle,
  });

  @override
  Widget build(BuildContext context) {
    final theme = ChatTheme.of(context);

    return Dismissible(
      key: Key(channel.id),
      background: _buildSwipeBackground(theme, true),
      secondaryBackground: _buildSwipeBackground(theme, false),
      confirmDismiss: (direction) async {
        if (direction == DismissDirection.endToStart) {
          onDelete?.call();
        } else {
          onMuteToggle?.call();
        }
        return false;
      },
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              Stack(
                children: [
                  ChatUserAvatar(
                    profile: otherUserProfile,
                    size: theme.avatarTheme.sizeLarge,
                  ),
                  if (isPinned)
                    Positioned(
                      top: 0,
                      right: 0,
                      child: Container(
                        width: 16,
                        height: 16,
                        decoration: BoxDecoration(
                          color: theme.colors.primary,
                          shape: BoxShape.circle,
                          border: Border.all(color: theme.colors.surface, width: 2),
                        ),
                        child: const Icon(Icons.push_pin, size: 10, color: Colors.white),
                      ),
                    ),
                ],
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            channel.displayName ?? otherUserProfile?.displayName ?? 'Unknown',
                            style: theme.textStyles.channelTitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (lastMessage != null)
                          Text(
                            _formatTime(lastMessage!.createdAt),
                            style: theme.textStyles.channelTimestamp,
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    if (typingUsers.isNotEmpty)
                      Row(
                        children: [
                          SizedBox(
                            width: 20,
                            height: 12,
                            child: ChatTypingIndicator(
                              typingUsers: typingUsers,
                              showUserNames: false,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            _buildTypingText(),
                            style: theme.textStyles.typingText.copyWith(fontSize: 14),
                          ),
                        ],
                      )
                    else if (lastMessage != null)
                      Row(
                        children: [
                          if (isMuted)
                            Padding(
                              padding: const EdgeInsets.only(right: 4),
                              child: Icon(
                                Icons.volume_off,
                                size: 14,
                                color: theme.colors.textSecondary,
                              ),
                            ),
                          Expanded(
                            child: Text(
                              _getLastMessagePreview(),
                              style: unreadCount > 0
                                  ? theme.textStyles.channelSubtitle.copyWith(
                                      fontWeight: FontWeight.w600,
                                    )
                                  : theme.textStyles.channelSubtitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (unreadCount > 0) ...[
                            const SizedBox(width: 8),
                            ChatUnreadBadge(count: unreadCount),
                          ],
                        ],
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSwipeBackground(ChatTheme theme, bool isLeft) {
    return Container(
      color: isLeft ? theme.colors.warning : theme.colors.error,
      alignment: isLeft ? Alignment.centerLeft : Alignment.centerRight,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Icon(
        isLeft ? Icons.volume_off : Icons.delete,
        color: Colors.white,
      ),
    );
  }

  String _buildTypingText() {
    if (typingUsers.isEmpty) return '';
    if (typingUsers.length == 1) return '${typingUsers[0]} is typing...';
    return '${typingUsers.length} people are typing...';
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
      case MessageType.text:
      default:
        return lastMessage!.content ?? '';
    }
  }

  String _formatTime(DateTime time) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final messageDate = DateTime(time.year, time.month, time.day);

    if (messageDate == today) {
      final hour = time.hour.toString().padLeft(2, '0');
      final minute = time.minute.toString().padLeft(2, '0');
      return '$hour:$minute';
    } else if (now.difference(messageDate).inDays < 7) {
      const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
      return days[time.weekday - 1];
    } else {
      final day = time.day.toString().padLeft(2, '0');
      final month = time.month.toString().padLeft(2, '0');
      return '$day/$month';
    }
  }
}
