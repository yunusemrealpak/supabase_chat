import 'dart:async';
import 'package:flutter/material.dart';
import 'package:supabase_chat_sdk/supabase_chat_sdk.dart';
import '../theme/chat_theme.dart';
import '../widgets/channel_list/channel_list_view.dart';

/// A pre-built screen displaying the list of chat channels.
///
/// This screen handles:
/// - Loading and displaying channels
/// - Pull-to-refresh
/// - Empty state
/// - Navigation to chat screen
class ChatChannelListScreen extends StatefulWidget {
  /// Called when a channel is selected.
  final void Function(Channel channel)? onChannelTap;

  /// AppBar title.
  final String? title;

  /// Custom app bar.
  final PreferredSizeWidget? appBar;

  /// Custom empty state widget.
  final Widget? emptyWidget;

  /// Custom loading widget.
  final Widget? loadingWidget;

  /// Custom floating action button.
  final Widget? floatingActionButton;

  /// Builder for channel list items.
  final Widget Function(BuildContext context, Channel channel, int index)?
      itemBuilder;

  const ChatChannelListScreen({
    super.key,
    this.onChannelTap,
    this.title,
    this.appBar,
    this.emptyWidget,
    this.loadingWidget,
    this.floatingActionButton,
    this.itemBuilder,
  });

  @override
  State<ChatChannelListScreen> createState() => _ChatChannelListScreenState();
}

class _ChatChannelListScreenState extends State<ChatChannelListScreen> {
  final ChatClient _client = ChatClient.instance;
  List<Channel> _channels = [];
  Map<String, Message> _lastMessages = {};
  Map<String, int> _unreadCounts = {};
  Map<String, Profile> _otherUsers = {};
  bool _isLoading = true;
  StreamSubscription? _channelSubscription;

  @override
  void initState() {
    super.initState();
    _subscribeToChannels();
  }

  @override
  void dispose() {
    _channelSubscription?.cancel();
    super.dispose();
  }

  void _subscribeToChannels() {
    _channelSubscription = _client.channels.watchChannels().listen((channels) async {
      if (!mounted) return;

      // Load additional data for each channel
      final lastMessages = <String, Message>{};
      final unreadCounts = <String, int>{};
      final otherUsers = <String, Profile>{};

      for (final channel in channels) {
        // Get last message using stream's first value
        try {
          final messages = await _client.messages
              .watchMessages(channel.id, limit: 1)
              .first;
          if (messages.isNotEmpty) {
            lastMessages[channel.id] = messages.first;
          }
        } catch (_) {}

        // Get unread count
        final countResult = await _client.channels.getUnreadCount(channel.id);
        if (countResult.isSuccess) {
          unreadCounts[channel.id] = countResult.valueOrNull ?? 0;
        }

        // Get other user for direct channels
        if (channel.type == ChannelType.direct) {
          final membersResult = await _client.channels.getMembers(channel.id);
          if (membersResult.isSuccess) {
            final members = membersResult.valueOrNull ?? [];
            final otherMember = members.where(
              (m) => m.userId != _client.currentUserId,
            ).firstOrNull;
            if (otherMember != null) {
              final profileResult = await _client.profiles.getProfile(otherMember.userId);
              if (profileResult.isSuccess && profileResult.valueOrNull != null) {
                otherUsers[channel.id] = profileResult.valueOrNull!;
              }
            }
          }
        }
      }

      if (mounted) {
        setState(() {
          _channels = channels;
          _lastMessages = lastMessages;
          _unreadCounts = unreadCounts;
          _otherUsers = otherUsers;
          _isLoading = false;
        });
      }
    });
  }

  Future<void> _refresh() async {
    // Re-subscribe to trigger refresh
    _channelSubscription?.cancel();
    setState(() => _isLoading = true);
    _subscribeToChannels();
  }

  @override
  Widget build(BuildContext context) {
    final theme = ChatTheme.of(context);

    return Scaffold(
      backgroundColor: theme.colors.channelBackground,
      appBar: widget.appBar ??
          AppBar(
            title: Text(widget.title ?? 'Messages'),
          ),
      body: ChatChannelListView(
        channels: _channels,
        lastMessages: _lastMessages,
        unreadCounts: _unreadCounts,
        otherUsers: _otherUsers,
        isLoading: _isLoading,
        emptyWidget: widget.emptyWidget,
        loadingWidget: widget.loadingWidget,
        itemBuilder: widget.itemBuilder,
        onChannelTap: widget.onChannelTap,
        onRefresh: _refresh,
      ),
      floatingActionButton: widget.floatingActionButton,
    );
  }
}
