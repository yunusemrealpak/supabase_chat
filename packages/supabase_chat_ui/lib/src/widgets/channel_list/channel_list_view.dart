import 'package:flutter/material.dart';
import 'package:supabase_chat_sdk/supabase_chat_sdk.dart';
import '../../theme/chat_theme.dart';
import 'channel_list_tile.dart';

/// A scrollable list view displaying chat channels.
///
/// Supports pull-to-refresh and empty state customization.
class ChatChannelListView extends StatelessWidget {
  /// List of channels to display.
  final List<Channel> channels;

  /// Map of channel IDs to their last messages.
  final Map<String, Message>? lastMessages;

  /// Map of channel IDs to unread counts.
  final Map<String, int>? unreadCounts;

  /// Map of channel IDs to other user profiles (for direct channels).
  final Map<String, Profile>? otherUsers;

  /// Called when a channel is tapped.
  final void Function(Channel channel)? onChannelTap;

  /// Called when a channel is long pressed.
  final void Function(Channel channel)? onChannelLongPress;

  /// Called when the list is pulled to refresh.
  final Future<void> Function()? onRefresh;

  /// Widget to display when the list is empty.
  final Widget? emptyWidget;

  /// Widget to display while loading.
  final Widget? loadingWidget;

  /// Whether the list is currently loading.
  final bool isLoading;

  /// Custom item builder for channel tiles.
  final Widget Function(BuildContext context, Channel channel, int index)?
      itemBuilder;

  /// Custom separator builder.
  final Widget Function(BuildContext context, int index)? separatorBuilder;

  const ChatChannelListView({
    super.key,
    required this.channels,
    this.lastMessages,
    this.unreadCounts,
    this.otherUsers,
    this.onChannelTap,
    this.onChannelLongPress,
    this.onRefresh,
    this.emptyWidget,
    this.loadingWidget,
    this.isLoading = false,
    this.itemBuilder,
    this.separatorBuilder,
  });

  @override
  Widget build(BuildContext context) {
    final theme = ChatTheme.of(context);

    if (isLoading) {
      return loadingWidget ??
          const Center(child: CircularProgressIndicator());
    }

    if (channels.isEmpty) {
      return emptyWidget ??
          Center(
            child: Text(
              'No conversations yet',
              style: TextStyle(color: theme.colors.timestamp),
            ),
          );
    }

    Widget listView = ListView.separated(
      itemCount: channels.length,
      separatorBuilder: separatorBuilder ??
          (context, index) => Divider(
                height: 1,
                color: theme.colors.divider,
                indent: 72,
              ),
      itemBuilder: (context, index) {
        final channel = channels[index];

        if (itemBuilder != null) {
          return itemBuilder!(context, channel, index);
        }

        return ChatChannelListTile(
          channel: channel,
          lastMessage: lastMessages?[channel.id],
          unreadCount: unreadCounts?[channel.id] ?? 0,
          otherUser: otherUsers?[channel.id],
          onTap: onChannelTap != null ? () => onChannelTap!(channel) : null,
          onLongPress: onChannelLongPress != null
              ? () => onChannelLongPress!(channel)
              : null,
        );
      },
    );

    if (onRefresh != null) {
      listView = RefreshIndicator(
        onRefresh: onRefresh!,
        child: listView,
      );
    }

    return listView;
  }
}
