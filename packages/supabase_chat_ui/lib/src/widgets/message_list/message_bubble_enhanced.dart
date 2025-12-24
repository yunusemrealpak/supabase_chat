import 'package:flutter/material.dart';
import 'package:supabase_chat_sdk/supabase_chat_sdk.dart';
import '../../theme/chat_theme.dart';
import '../attachments/image_attachment.dart';
import '../attachments/image_viewer.dart';
import '../attachments/file_attachment.dart';
import '../attachments/voice_message_player.dart';
import '../reactions/reactions_list.dart';
import '../reactions/reaction_picker.dart';
import '../user_avatar/user_avatar.dart';

/// Enhanced message bubble with reactions, attachments, reply support.
///
/// Supports:
/// - All message types (text, image, video, file, voice)
/// - Reactions display and interaction
/// - Reply/Quote messages
/// - Long press menu (copy, delete, reply, forward, react)
/// - Read receipts
/// - Message status indicators
class ChatMessageBubbleEnhanced extends StatelessWidget {
  final Message message;
  final bool isOwnMessage;
  final Profile? senderProfile;
  final bool showAvatar;
  final bool showSenderName;

  // Reply/Quote
  final Message? repliedMessage;

  // Reactions
  final Map<String, int>? reactions;
  final Set<String>? userReactions;
  final void Function(String emoji)? onReactionTap;
  final VoidCallback? onAddReaction;

  // Actions
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final VoidCallback? onReply;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final VoidCallback? onCopy;

  // Attachment handling
  final void Function(String url)? onImageTap;
  final void Function(String url)? onFileTap;

  // Voice message
  final VoidCallback? onVoicePlayPause;
  final bool? isVoicePlaying;
  final Duration? voicePosition;

  const ChatMessageBubbleEnhanced({
    super.key,
    required this.message,
    required this.isOwnMessage,
    this.senderProfile,
    this.showAvatar = true,
    this.showSenderName = false,
    this.repliedMessage,
    this.reactions,
    this.userReactions,
    this.onReactionTap,
    this.onAddReaction,
    this.onTap,
    this.onLongPress,
    this.onReply,
    this.onEdit,
    this.onDelete,
    this.onCopy,
    this.onImageTap,
    this.onFileTap,
    this.onVoicePlayPause,
    this.isVoicePlaying,
    this.voicePosition,
  });

  @override
  Widget build(BuildContext context) {
    final theme = ChatTheme.of(context);

    return Padding(
      padding: EdgeInsets.only(
        left: isOwnMessage ? 48 : theme.screenPadding,
        right: isOwnMessage ? theme.screenPadding : 48,
        bottom: theme.messageTheme.messageBubbleSpacing,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisAlignment:
            isOwnMessage ? MainAxisAlignment.end : MainAxisAlignment.start,
        children: [
          // Avatar (left side for others)
          if (!isOwnMessage && showAvatar)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChatUserAvatar(
                profile: senderProfile,
                size: theme.avatarTheme.sizeMedium,
              ),
            ),

          // Message content
          Flexible(
            child: Column(
              crossAxisAlignment: isOwnMessage
                  ? CrossAxisAlignment.end
                  : CrossAxisAlignment.start,
              children: [
                // Sender name (for group chats)
                if (!isOwnMessage && showSenderName && senderProfile != null)
                  Padding(
                    padding: const EdgeInsets.only(left: 12, bottom: 4),
                    child: Text(
                      senderProfile!.displayName,
                      style: theme.textStyles.senderName,
                    ),
                  ),

                // Message bubble
                GestureDetector(
                  onTap: onTap,
                  onLongPress: () => _showMessageMenu(context, theme),
                  child: Container(
                    constraints: BoxConstraints(
                      maxWidth: MediaQuery.of(context).size.width *
                          theme.messageTheme.maxBubbleWidth,
                    ),
                    decoration: BoxDecoration(
                      color: isOwnMessage
                          ? theme.messageTheme.messageBubbleColorOwn
                          : theme.messageTheme.messageBubbleColor,
                      borderRadius: _getBubbleRadius(theme),
                      boxShadow: theme.messageTheme.messageShadow,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Replied message (if any)
                        if (repliedMessage != null)
                          _ReplyPreview(
                            message: repliedMessage!,
                            theme: theme,
                          ),

                        // Message content based on type
                        _buildMessageContent(context, theme),

                        // Reactions
                        if (reactions != null && reactions!.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(
                              left: 12,
                              right: 12,
                              top: 4,
                              bottom: 8,
                            ),
                            child: ChatReactionsList(
                              reactions: reactions!,
                              userReactions: userReactions ?? {},
                              onReactionTap: onReactionTap,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),

                // Timestamp and status
                Padding(
                  padding: const EdgeInsets.only(top: 4, left: 12, right: 12),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _formatTime(message.createdAt),
                        style: theme.textStyles.messageTimestamp,
                      ),
                      if (message.updatedAt != message.createdAt) ...[
                        const SizedBox(width: 4),
                        Text(
                          '(edited)',
                          style: theme.textStyles.messageEdited,
                        ),
                      ],
                      if (isOwnMessage) ...[
                        const SizedBox(width: 4),
                        _MessageStatusIcon(
                          status: message.status,
                          theme: theme,
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Avatar (right side for own messages)
          if (isOwnMessage && showAvatar)
            Padding(
              padding: const EdgeInsets.only(left: 8),
              child: ChatUserAvatar(
                profile: senderProfile,
                size: theme.avatarTheme.sizeMedium,
              ),
            ),
        ],
      ),
    );
  }

  BorderRadius _getBubbleRadius(ChatTheme theme) {
    // Adjust corners based on message alignment
    if (isOwnMessage) {
      return const BorderRadius.only(
        topLeft: Radius.circular(16),
        topRight: Radius.circular(16),
        bottomLeft: Radius.circular(16),
        bottomRight: Radius.circular(4),
      );
    } else {
      return const BorderRadius.only(
        topLeft: Radius.circular(16),
        topRight: Radius.circular(16),
        bottomLeft: Radius.circular(4),
        bottomRight: Radius.circular(16),
      );
    }
  }

  Widget _buildMessageContent(BuildContext context, ChatTheme theme) {
    switch (message.type) {
      case MessageType.image:
        return _buildImageMessage(context, theme);
      case MessageType.video:
        return _buildVideoMessage(context, theme);
      case MessageType.file:
        return _buildFileMessage(context, theme);
      case MessageType.text:
      default:
        return _buildTextMessage(theme);
    }
  }

  Widget _buildTextMessage(ChatTheme theme) {
    if (message.content == null || message.content!.isEmpty) {
      return Padding(
        padding: theme.messageTheme.messagePadding,
        child: Text(
          'Message deleted',
          style: theme.textStyles.messageDeleted,
        ),
      );
    }

    return Padding(
      padding: theme.messageTheme.messagePadding,
      child: Text(
        message.content!,
        style: isOwnMessage
            ? theme.textStyles.messageTextOwn
            : theme.textStyles.messageText,
      ),
    );
  }

  Widget _buildImageMessage(BuildContext context, ChatTheme theme) {
    final metadata = message.metadata;
    if (metadata?.fileUrl == null) {
      return _buildTextMessage(theme);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        ChatImageAttachment(
          imageUrl: metadata!.fileUrl!,
          onTap: () {
            if (onImageTap != null) {
              onImageTap!(metadata.fileUrl!);
            } else {
              ChatImageViewer.show(
                context: context,
                imageUrls: [metadata.fileUrl!],
              );
            }
          },
        ),
        if (message.content != null && message.content!.isNotEmpty)
          Padding(
            padding: theme.messageTheme.messagePadding,
            child: Text(
              message.content!,
              style: isOwnMessage
                  ? theme.textStyles.messageTextOwn
                  : theme.textStyles.messageText,
            ),
          ),
      ],
    );
  }

  Widget _buildVideoMessage(BuildContext context, ChatTheme theme) {
    // Video thumbnail with play icon
    final metadata = message.metadata;
    if (metadata?.fileUrl == null) {
      return _buildTextMessage(theme);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Stack(
          alignment: Alignment.center,
          children: [
            ChatImageAttachment(
              imageUrl: metadata!.fileUrl!, // Thumbnail
              onTap: () => onFileTap?.call(metadata.fileUrl!),
            ),
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.6),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.play_arrow,
                color: Colors.white,
                size: 36,
              ),
            ),
          ],
        ),
        if (message.content != null && message.content!.isNotEmpty)
          Padding(
            padding: theme.messageTheme.messagePadding,
            child: Text(
              message.content!,
              style: isOwnMessage
                  ? theme.textStyles.messageTextOwn
                  : theme.textStyles.messageText,
            ),
          ),
      ],
    );
  }

  Widget _buildFileMessage(BuildContext context, ChatTheme theme) {
    final metadata = message.metadata;
    if (metadata?.fileUrl == null) {
      return _buildTextMessage(theme);
    }

    // Check if it's a voice message
    if (metadata.mimeType?.startsWith('audio/') == true) {
      return ChatVoiceMessagePlayer(
        audioUrl: metadata.fileUrl!,
        duration: Duration(milliseconds: metadata.extra?['duration'] ?? 0),
        isOwnMessage: isOwnMessage,
        onPlayPause: onVoicePlayPause,
        isPlaying: isVoicePlaying ?? false,
        currentPosition: voicePosition,
      );
    }

    // Regular file
    return ChatFileAttachment(
      fileName: metadata.fileName ?? 'File',
      fileSize: metadata.fileSize,
      fileUrl: metadata.fileUrl!,
      onTap: () => onFileTap?.call(metadata.fileUrl!),
    );
  }

  String _formatTime(DateTime time) {
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  void _showMessageMenu(BuildContext context, ChatTheme theme) {
    if (onLongPress != null) {
      onLongPress!();
      return;
    }

    // Show default menu
    showModalBottomSheet(
      context: context,
      builder: (context) => _MessageActionSheet(
        message: message,
        isOwnMessage: isOwnMessage,
        onReply: onReply,
        onEdit: onEdit,
        onDelete: onDelete,
        onCopy: onCopy,
        onAddReaction: onAddReaction,
        theme: theme,
      ),
    );
  }
}

// Helper widgets
class _ReplyPreview extends StatelessWidget {
  final Message message;
  final ChatTheme theme;

  const _ReplyPreview({
    required this.message,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(8),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: theme.messageTheme.replyBackgroundColor,
        borderRadius: BorderRadius.circular(8),
        border: Border(
          left: BorderSide(
            color: theme.messageTheme.replyBorderColor,
            width: theme.messageTheme.replyBorderWidth,
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            message.senderId, // Show sender name
            style: theme.textStyles.senderName.copyWith(fontSize: 12),
          ),
          const SizedBox(height: 2),
          Text(
            message.content ?? 'Attachment',
            style: theme.textStyles.messageText.copyWith(fontSize: 13),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _MessageStatusIcon extends StatelessWidget {
  final MessageStatus status;
  final ChatTheme theme;

  const _MessageStatusIcon({
    required this.status,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) {
    IconData icon;
    Color color = theme.colors.textSecondary;

    switch (status) {
      case MessageStatus.pending:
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
        color = theme.colors.error;
        break;
    }

    return Icon(icon, size: 14, color: color);
  }
}

class _MessageActionSheet extends StatelessWidget {
  final Message message;
  final bool isOwnMessage;
  final VoidCallback? onReply;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final VoidCallback? onCopy;
  final VoidCallback? onAddReaction;
  final ChatTheme theme;

  const _MessageActionSheet({
    required this.message,
    required this.isOwnMessage,
    this.onReply,
    this.onEdit,
    this.onDelete,
    this.onCopy,
    this.onAddReaction,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (onAddReaction != null)
            ListTile(
              leading: const Icon(Icons.add_reaction_outlined),
              title: const Text('Add reaction'),
              onTap: () {
                Navigator.pop(context);
                onAddReaction!();
              },
            ),
          if (onReply != null)
            ListTile(
              leading: const Icon(Icons.reply),
              title: const Text('Reply'),
              onTap: () {
                Navigator.pop(context);
                onReply!();
              },
            ),
          if (onCopy != null && message.content != null)
            ListTile(
              leading: const Icon(Icons.copy),
              title: const Text('Copy'),
              onTap: () {
                Navigator.pop(context);
                onCopy!();
              },
            ),
          if (isOwnMessage && onEdit != null)
            ListTile(
              leading: const Icon(Icons.edit),
              title: const Text('Edit'),
              onTap: () {
                Navigator.pop(context);
                onEdit!();
              },
            ),
          if (isOwnMessage && onDelete != null)
            ListTile(
              leading: Icon(Icons.delete, color: theme.colors.error),
              title: Text('Delete', style: TextStyle(color: theme.colors.error)),
              onTap: () {
                Navigator.pop(context);
                onDelete!();
              },
            ),
        ],
      ),
    );
  }
}
