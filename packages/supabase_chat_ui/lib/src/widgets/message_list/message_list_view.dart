import 'package:flutter/material.dart';
import 'package:supabase_chat_sdk/supabase_chat_sdk.dart';
import '../../theme/chat_theme.dart';
import 'message_bubble.dart';

/// A scrollable list view displaying chat messages.
///
/// Messages are displayed in reverse order (newest at bottom).
/// Supports grouping by date and showing sender avatars.
class ChatMessageListView extends StatelessWidget {
  /// List of messages to display.
  final List<Message> messages;

  /// The current user's ID.
  final String currentUserId;

  /// Map of user IDs to their profiles.
  final Map<String, Profile>? userProfiles;

  /// Called when a message is tapped.
  final void Function(Message message)? onMessageTap;

  /// Called when a message is long pressed.
  final void Function(Message message)? onMessageLongPress;

  /// Called when user scrolls to load more messages.
  final Future<void> Function()? onLoadMore;

  /// Whether to show user avatars.
  final bool showAvatars;

  /// Whether to show sender names (for group chats).
  final bool showSenderNames;

  /// Whether to show date separators.
  final bool showDateSeparators;

  /// Widget to display when the list is empty.
  final Widget? emptyWidget;

  /// Widget to display while loading.
  final Widget? loadingWidget;

  /// Whether the list is currently loading.
  final bool isLoading;

  /// Whether more messages are being loaded.
  final bool isLoadingMore;

  /// Custom item builder for message bubbles.
  final Widget Function(BuildContext context, Message message, int index)?
      itemBuilder;

  /// Scroll controller for the list.
  final ScrollController? scrollController;

  const ChatMessageListView({
    super.key,
    required this.messages,
    required this.currentUserId,
    this.userProfiles,
    this.onMessageTap,
    this.onMessageLongPress,
    this.onLoadMore,
    this.showAvatars = true,
    this.showSenderNames = false,
    this.showDateSeparators = true,
    this.emptyWidget,
    this.loadingWidget,
    this.isLoading = false,
    this.isLoadingMore = false,
    this.itemBuilder,
    this.scrollController,
  });

  @override
  Widget build(BuildContext context) {
    final theme = ChatTheme.of(context);

    if (isLoading) {
      return loadingWidget ??
          const Center(child: CircularProgressIndicator());
    }

    if (messages.isEmpty) {
      return emptyWidget ??
          Center(
            child: Text(
              'No messages yet',
              style: TextStyle(color: theme.colors.timestamp),
            ),
          );
    }

    return NotificationListener<ScrollNotification>(
      onNotification: (notification) {
        if (notification is ScrollEndNotification &&
            notification.metrics.pixels >=
                notification.metrics.maxScrollExtent - 100 &&
            onLoadMore != null &&
            !isLoadingMore) {
          onLoadMore!();
        }
        return false;
      },
      child: ListView.builder(
        controller: scrollController,
        reverse: true,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 16),
        itemCount: messages.length + (isLoadingMore ? 1 : 0),
        itemBuilder: (context, index) {
          if (isLoadingMore && index == messages.length) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: CircularProgressIndicator(),
              ),
            );
          }

          final message = messages[index];
          final isMe = message.userId == currentUserId;
          final profile = userProfiles?[message.userId];

          // Check if we should show date separator
          final showDateSeparator = showDateSeparators &&
              _shouldShowDateSeparator(index);

          if (itemBuilder != null) {
            return Column(
              children: [
                if (showDateSeparator) _buildDateSeparator(context, message),
                itemBuilder!(context, message, index),
              ],
            );
          }

          return Column(
            children: [
              if (showDateSeparator) _buildDateSeparator(context, message),
              ChatMessageBubble(
                message: message,
                isMe: isMe,
                senderProfile: profile,
                showAvatar: showAvatars && !isMe,
                showSenderName: showSenderNames && !isMe,
                onTap: onMessageTap != null ? () => onMessageTap!(message) : null,
                onLongPress: onMessageLongPress != null
                    ? () => onMessageLongPress!(message)
                    : null,
              ),
            ],
          );
        },
      ),
    );
  }

  bool _shouldShowDateSeparator(int index) {
    if (index == messages.length - 1) return true;

    final current = messages[index];
    final previous = messages[index + 1];

    return !_isSameDay(current.createdAt, previous.createdAt);
  }

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  Widget _buildDateSeparator(BuildContext context, Message message) {
    final theme = ChatTheme.of(context);
    final now = DateTime.now();
    final messageDate = message.createdAt;

    String dateText;
    if (_isSameDay(messageDate, now)) {
      dateText = 'Today';
    } else if (_isSameDay(messageDate, now.subtract(const Duration(days: 1)))) {
      dateText = 'Yesterday';
    } else {
      dateText = '${messageDate.day}/${messageDate.month}/${messageDate.year}';
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(
            color: theme.colors.receivedMessageBackground,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            dateText,
            style: TextStyle(
              fontSize: 12,
              color: theme.colors.timestamp,
            ),
          ),
        ),
      ),
    );
  }
}
