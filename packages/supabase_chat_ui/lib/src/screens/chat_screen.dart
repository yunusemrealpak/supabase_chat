import 'dart:async';
import 'package:flutter/material.dart';
import 'package:supabase_chat_sdk/supabase_chat_sdk.dart';
import '../theme/chat_theme.dart';
import '../widgets/message_list/message_list_view.dart';
import '../widgets/message_input/message_input.dart';
import '../widgets/user_avatar/user_avatar.dart';

/// A pre-built chat screen for a single channel.
///
/// This screen handles:
/// - Loading and displaying messages
/// - Sending new messages
/// - Real-time message updates
/// - File attachments
class ChatScreen extends StatefulWidget {
  /// The channel to display.
  final Channel channel;

  /// The other user's profile (for direct channels).
  final Profile? otherUser;

  /// Custom app bar.
  final PreferredSizeWidget? appBar;

  /// Custom empty state widget.
  final Widget? emptyWidget;

  /// Custom loading widget.
  final Widget? loadingWidget;

  /// Called when the back button is pressed.
  final VoidCallback? onBackPressed;

  /// Called when the app bar is tapped.
  final VoidCallback? onAppBarTap;

  /// Called when attachment button is pressed.
  final VoidCallback? onAttachmentPressed;

  /// Builder for message bubbles.
  final Widget Function(BuildContext context, Message message, int index)?
      messageBuilder;

  /// Builder for message input.
  final Widget Function(BuildContext context, void Function(String) onSend)?
      inputBuilder;

  const ChatScreen({
    super.key,
    required this.channel,
    this.otherUser,
    this.appBar,
    this.emptyWidget,
    this.loadingWidget,
    this.onBackPressed,
    this.onAppBarTap,
    this.onAttachmentPressed,
    this.messageBuilder,
    this.inputBuilder,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final ChatClient _client = ChatClient.instance;
  final ScrollController _scrollController = ScrollController();
  List<Message> _messages = [];
  Map<String, Profile> _userProfiles = {};
  int _memberCount = 0;
  bool _isLoading = true;
  bool _isLoadingMore = false;
  bool _hasMore = true;
  StreamSubscription? _messageSubscription;

  @override
  void initState() {
    super.initState();
    _loadInitialData();
    _subscribeToMessages();
  }

  @override
  void dispose() {
    _messageSubscription?.cancel();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadInitialData() async {
    // Load member count for group channels
    if (widget.channel.type != ChannelType.direct) {
      final membersResult = await _client.channels.getMembers(widget.channel.id);
      if (membersResult.isSuccess && mounted) {
        setState(() {
          _memberCount = membersResult.valueOrNull?.length ?? 0;
        });
      }
    }

    // Mark channel as read
    await _client.channels.updateLastRead(widget.channel.id);
  }

  void _subscribeToMessages() {
    _messageSubscription = _client.messages
        .watchMessages(widget.channel.id)
        .listen((messages) async {
      if (!mounted) return;

      // Load user profiles for new messages
      final newUserIds = messages
          .where((m) => m.userId != null)
          .map((m) => m.userId!)
          .where((id) => !_userProfiles.containsKey(id))
          .toSet();

      for (final userId in newUserIds) {
        final profileResult = await _client.profiles.getProfile(userId);
        if (profileResult.isSuccess && profileResult.valueOrNull != null) {
          _userProfiles[userId] = profileResult.valueOrNull!;
        }
      }

      if (mounted) {
        setState(() {
          _messages = messages;
          _isLoading = false;
          _hasMore = messages.length >= 50;
        });
      }

      // Mark as read when new messages arrive
      _client.channels.updateLastRead(widget.channel.id);
    });
  }

  Future<void> _loadMoreMessages() async {
    if (_isLoadingMore || !_hasMore || _messages.isEmpty) return;

    setState(() => _isLoadingMore = true);

    try {
      final lastMessage = _messages.last;
      final olderMessages = await _client.messages
          .watchMessagesPaginated(
            widget.channel.id,
            limit: 50,
            beforeMessageId: lastMessage.id,
          )
          .first;

      // Load user profiles for older messages
      final newUserIds = olderMessages
          .where((m) => m.userId != null)
          .map((m) => m.userId!)
          .where((id) => !_userProfiles.containsKey(id))
          .toSet();

      for (final userId in newUserIds) {
        final profileResult = await _client.profiles.getProfile(userId);
        if (profileResult.isSuccess && profileResult.valueOrNull != null) {
          _userProfiles[userId] = profileResult.valueOrNull!;
        }
      }

      if (mounted) {
        setState(() {
          _messages = [..._messages, ...olderMessages];
          _isLoadingMore = false;
          _hasMore = olderMessages.length >= 50;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoadingMore = false);
      }
    }
  }

  Future<void> _sendMessage(String text) async {
    final result = await _client.messages.sendMessage(
      channelId: widget.channel.id,
      content: text,
    );

    if (result.isFailure && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to send message: ${result.exceptionOrNull}')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = ChatTheme.of(context);
    final isDirect = widget.channel.type == ChannelType.direct;

    return Scaffold(
      backgroundColor: theme.colors.channelBackground,
      appBar: widget.appBar ?? _buildAppBar(context, theme, isDirect),
      body: Column(
        children: [
          Expanded(
            child: ChatMessageListView(
              messages: _messages,
              currentUserId: _client.currentUserId,
              userProfiles: _userProfiles,
              isLoading: _isLoading,
              isLoadingMore: _isLoadingMore,
              emptyWidget: widget.emptyWidget,
              loadingWidget: widget.loadingWidget,
              itemBuilder: widget.messageBuilder,
              scrollController: _scrollController,
              showSenderNames: !isDirect,
              onLoadMore: _loadMoreMessages,
            ),
          ),
          widget.inputBuilder?.call(context, _sendMessage) ??
              ChatMessageInput(
                onSend: _sendMessage,
                onAttachmentPressed: widget.onAttachmentPressed,
              ),
        ],
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(
    BuildContext context,
    ChatTheme theme,
    bool isDirect,
  ) {
    final title = isDirect
        ? widget.otherUser?.username ?? 'Chat'
        : widget.channel.metadata.name ?? 'Group Chat';

    final subtitle = isDirect
        ? (widget.otherUser?.isOnline == true ? 'Online' : 'Offline')
        : '$_memberCount members';

    return AppBar(
      leading: IconButton(
        icon: const Icon(Icons.arrow_back),
        onPressed: widget.onBackPressed ?? () => Navigator.of(context).pop(),
      ),
      title: GestureDetector(
        onTap: widget.onAppBarTap,
        child: Row(
          children: [
            ChatUserAvatar(
              profile: widget.otherUser,
              imageUrl: isDirect
                  ? widget.otherUser?.avatarUrl
                  : widget.channel.metadata.imageUrl,
              size: 36,
              showOnlineStatus: isDirect,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 12,
                      color: isDirect && widget.otherUser?.isOnline == true
                          ? theme.colors.onlineIndicator
                          : null,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
