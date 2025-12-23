import 'package:flutter/material.dart';
import 'package:supabase_chat_sdk/supabase_chat_sdk.dart';
import '../../theme/chat_theme.dart';
import '../user_avatar/user_avatar.dart';

/// A message bubble widget for displaying individual chat messages.
///
/// Supports text, image, video, and file message types.
/// Shows sender avatar, name, timestamp, and message status.
class ChatMessageBubble extends StatelessWidget {
  /// The message to display.
  final Message message;

  /// Whether this message was sent by the current user.
  final bool isMe;

  /// The sender's profile.
  final Profile? senderProfile;

  /// Whether to show the sender's avatar.
  final bool showAvatar;

  /// Whether to show the sender's name.
  final bool showSenderName;

  /// Called when the bubble is tapped.
  final VoidCallback? onTap;

  /// Called when the bubble is long pressed.
  final VoidCallback? onLongPress;

  /// Custom content builder for the message.
  final Widget Function(BuildContext context, Message message)? contentBuilder;

  const ChatMessageBubble({
    super.key,
    required this.message,
    required this.isMe,
    this.senderProfile,
    this.showAvatar = true,
    this.showSenderName = false,
    this.onTap,
    this.onLongPress,
    this.contentBuilder,
  });

  @override
  Widget build(BuildContext context) {
    final theme = ChatTheme.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!isMe && showAvatar) ...[
            ChatUserAvatar(
              profile: senderProfile,
              size: 32,
              showOnlineStatus: false,
            ),
            const SizedBox(width: 8),
          ] else if (!isMe && !showAvatar) ...[
            const SizedBox(width: 40),
          ],
          Flexible(
            child: GestureDetector(
              onTap: onTap,
              onLongPress: onLongPress,
              child: Column(
                crossAxisAlignment:
                    isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                children: [
                  if (showSenderName && senderProfile != null)
                    Padding(
                      padding: const EdgeInsets.only(left: 12, bottom: 4),
                      child: Text(
                        senderProfile!.username ?? 'Unknown',
                        style: theme.senderNameStyle ??
                            TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: theme.colors.timestamp,
                            ),
                      ),
                    ),
                  Container(
                    constraints: BoxConstraints(
                      maxWidth: MediaQuery.of(context).size.width * 0.75,
                    ),
                    padding: theme.messagePadding,
                    decoration: BoxDecoration(
                      color: isMe
                          ? theme.colors.sentMessageBackground
                          : theme.colors.receivedMessageBackground,
                      borderRadius: _getBubbleRadius(theme),
                    ),
                    child: contentBuilder != null
                        ? contentBuilder!(context, message)
                        : _buildContent(context, theme),
                  ),
                  const SizedBox(height: 2),
                  _buildMetadata(theme),
                ],
              ),
            ),
          ),
          if (isMe) const SizedBox(width: 8),
        ],
      ),
    );
  }

  BorderRadius _getBubbleRadius(ChatTheme theme) {
    final radius = theme.messageBubbleRadius;

    if (isMe) {
      return BorderRadius.only(
        topLeft: radius.topLeft,
        topRight: radius.topRight,
        bottomLeft: radius.bottomLeft,
        bottomRight: const Radius.circular(4),
      );
    } else {
      return BorderRadius.only(
        topLeft: radius.topLeft,
        topRight: radius.topRight,
        bottomLeft: const Radius.circular(4),
        bottomRight: radius.bottomRight,
      );
    }
  }

  Widget _buildContent(BuildContext context, ChatTheme theme) {
    switch (message.type) {
      case MessageType.image:
        return _buildImageContent(context, theme);
      case MessageType.video:
        return _buildVideoContent(context, theme);
      case MessageType.file:
        return _buildFileContent(context, theme);
      case MessageType.system:
        return _buildSystemContent(theme);
      default:
        return _buildTextContent(theme);
    }
  }

  Widget _buildTextContent(ChatTheme theme) {
    return Text(
      message.content ?? '',
      style: theme.messageTextStyle ??
          TextStyle(
            color: isMe
                ? theme.colors.sentMessageText
                : theme.colors.receivedMessageText,
          ),
    );
  }

  Widget _buildImageContent(BuildContext context, ChatTheme theme) {
    final mediaUrl = message.metadata.fileUrl;
    if (mediaUrl == null) return _buildTextContent(theme);

    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: Image.network(
        mediaUrl,
        fit: BoxFit.cover,
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) return child;
          return SizedBox(
            width: 200,
            height: 150,
            child: Center(
              child: CircularProgressIndicator(
                value: loadingProgress.expectedTotalBytes != null
                    ? loadingProgress.cumulativeBytesLoaded /
                        loadingProgress.expectedTotalBytes!
                    : null,
              ),
            ),
          );
        },
        errorBuilder: (context, error, stackTrace) {
          return Container(
            width: 200,
            height: 150,
            color: theme.colors.receivedMessageBackground,
            child: Icon(
              Icons.broken_image,
              color: theme.colors.timestamp,
            ),
          );
        },
      ),
    );
  }

  Widget _buildVideoContent(BuildContext context, ChatTheme theme) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          Icons.play_circle_outline,
          color: isMe
              ? theme.colors.sentMessageText
              : theme.colors.receivedMessageText,
        ),
        const SizedBox(width: 8),
        Text(
          'Video',
          style: TextStyle(
            color: isMe
                ? theme.colors.sentMessageText
                : theme.colors.receivedMessageText,
          ),
        ),
      ],
    );
  }

  Widget _buildFileContent(BuildContext context, ChatTheme theme) {
    final fileName = message.metadata.fileName ?? 'File';

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          Icons.attach_file,
          color: isMe
              ? theme.colors.sentMessageText
              : theme.colors.receivedMessageText,
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            fileName,
            style: TextStyle(
              color: isMe
                  ? theme.colors.sentMessageText
                  : theme.colors.receivedMessageText,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  Widget _buildSystemContent(ChatTheme theme) {
    return Text(
      message.content ?? '',
      style: TextStyle(
        fontStyle: FontStyle.italic,
        color: theme.colors.timestamp,
      ),
      textAlign: TextAlign.center,
    );
  }

  Widget _buildMetadata(ChatTheme theme) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          _formatTime(message.createdAt),
          style: theme.timestampStyle ??
              TextStyle(
                fontSize: 11,
                color: theme.colors.timestamp,
              ),
        ),
        if (isMe) ...[
          const SizedBox(width: 4),
          _buildStatusIcon(theme),
        ],
      ],
    );
  }

  Widget _buildStatusIcon(ChatTheme theme) {
    IconData icon;
    Color color = theme.colors.timestamp;

    switch (message.status) {
      case MessageStatus.sending:
        icon = Icons.access_time;
        break;
      case MessageStatus.sent:
        icon = Icons.check;
        break;
      case MessageStatus.delivered:
        icon = Icons.done_all;
        break;
      case MessageStatus.read:
        icon = Icons.done_all;
        color = theme.colors.primary;
        break;
      case MessageStatus.failed:
        icon = Icons.error_outline;
        color = theme.colors.unreadBadge;
        break;
      default:
        icon = Icons.check;
    }

    return Icon(icon, size: 14, color: color);
  }

  String _formatTime(DateTime dateTime) {
    return '${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';
  }
}
