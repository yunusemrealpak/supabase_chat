import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_chat_sdk/supabase_chat_sdk.dart';
import 'package:supabase_chat_ui/supabase_chat_ui.dart';

/// Chat screen with lazy channel creation.
///
/// Features:
/// - Checks for existing direct channel between two users
/// - If no channel exists, shows empty chat
/// - Creates channel automatically when first message is sent
/// - All subsequent messages go to the created channel
class LazyChatScreen extends StatefulWidget {
  final String currentUserId;
  final Profile otherUser;

  const LazyChatScreen({
    super.key,
    required this.currentUserId,
    required this.otherUser,
  });

  @override
  State<LazyChatScreen> createState() => _LazyChatScreenState();
}

class _LazyChatScreenState extends State<LazyChatScreen> {
  final _client = ChatClient.instance;
  final _messageController = TextEditingController();
  final _scrollController = ScrollController();

  Channel? _channel;
  List<Message> _messages = [];
  bool _isLoadingChannel = true;
  bool _isSendingFirstMessage = false;
  StreamSubscription? _messageSubscription;

  @override
  void initState() {
    super.initState();
    _findExistingChannel();
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    _messageSubscription?.cancel();
    super.dispose();
  }

  /// Find existing direct channel between current user and other user.
  Future<void> _findExistingChannel() async {
    setState(() => _isLoadingChannel = true);

    try {
      // Query direct channels from local database
      final directChannelsStream = _client.db.watch(
        '''
        SELECT DISTINCT c.* FROM channels c
        INNER JOIN channel_members cm1 ON cm1.channel_id = c.id
        INNER JOIN channel_members cm2 ON cm2.channel_id = c.id
        WHERE c.type = 'direct'
          AND cm1.user_id = ?
          AND cm2.user_id = ?
        LIMIT 1
        ''',
        parameters: [widget.currentUserId, widget.otherUser.id],
      );

      // Get first result
      final channels = await directChannelsStream.first;

      if (channels.isNotEmpty) {
        final channel = Channel.fromRow(channels.first);
        setState(() {
          _channel = channel;
          _isLoadingChannel = false;
        });
        _subscribeToMessages();
      } else {
        setState(() => _isLoadingChannel = false);
      }
    } catch (e) {
      setState(() => _isLoadingChannel = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error finding channel: $e')),
        );
      }
    }
  }

  void _subscribeToMessages() {
    if (_channel == null) return;

    _messageSubscription =
        _client.messages.watchMessages(_channel!.id).listen((messages) {
      if (mounted) {
        setState(() => _messages = messages);
      }
    });
  }

  /// Create direct channel and send first message.
  Future<void> _createChannelAndSendMessage(String text) async {
    if (text.trim().isEmpty) return;

    setState(() => _isSendingFirstMessage = true);

    try {
      // Use SDK's getOrCreateDirectChannel method
      final channelResult =
          await _client.channels.getOrCreateDirectChannel(widget.otherUser.id);

      if (channelResult.isFailure) {
        throw Exception(channelResult.exceptionOrNull?.toString() ??
            'Failed to create channel');
      }

      final newChannel = channelResult.valueOrNull!;

      // Send the message
      final sendResult = await _client.messages.sendMessage(
        channelId: newChannel.id,
        content: text,
        type: MessageType.text,
      );

      if (sendResult.isFailure) {
        throw Exception(
            sendResult.exceptionOrNull?.toString() ?? 'Failed to send message');
      }

      // Update state
      setState(() {
        _channel = newChannel;
        _isSendingFirstMessage = false;
      });

      _messageController.clear();
      _subscribeToMessages();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✓ Channel created and message sent!'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      setState(() => _isSendingFirstMessage = false);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to send message: $e')),
        );
      }
    }
  }

  /// Send message to existing channel.
  Future<void> _sendMessage(String text) async {
    if (text.trim().isEmpty || _channel == null) return;

    final result = await _client.messages.sendMessage(
      channelId: _channel!.id,
      content: text,
      type: MessageType.text,
    );

    if (result.isSuccess) {
      _messageController.clear();
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to send: ${result.exceptionOrNull}')),
        );
      }
    }
  }

  void _handleSendMessage() {
    final text = _messageController.text;

    if (_channel == null) {
      // No channel exists yet - create it and send first message
      _createChannelAndSendMessage(text);
    } else {
      // Channel exists - send message normally
      _sendMessage(text);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = ChatTheme.of(context);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        title: Row(
          children: [
            ChatUserAvatar(
              profile: widget.otherUser,
              size: 36,
              showOnlineStatus: true,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.otherUser.displayName,
                    style: const TextStyle(fontSize: 16),
                  ),
                  Text(
                    widget.otherUser.status.isOnline ? 'Online' : 'Offline',
                    style: TextStyle(
                      fontSize: 12,
                      color: widget.otherUser.status.isOnline
                          ? theme.colors.onlineIndicator
                          : theme.colors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          // Status banner
          if (_isLoadingChannel)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              color: Colors.blue.shade50,
              child: const Row(
                children: [
                  SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  SizedBox(width: 12),
                  Text('Checking for existing conversation...'),
                ],
              ),
            )
          else if (_channel == null && !_isSendingFirstMessage)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              color: theme.colors.warning.withValues(alpha: 0.1),
              child: Row(
                children: [
                  Icon(Icons.info_outline,
                      size: 20, color: theme.colors.warning),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'No conversation yet. Send a message to start!',
                      style: TextStyle(fontSize: 13),
                    ),
                  ),
                ],
              ),
            ),

          // Messages area
          Expanded(
            child: _buildMessagesArea(theme),
          ),

          // Input area
          _buildInputArea(theme),
        ],
      ),
    );
  }

  Widget _buildMessagesArea(ChatTheme theme) {
    if (_isLoadingChannel) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_channel == null) {
      // No channel yet - show empty state
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.chat_bubble_outline, size: 64, color: Colors.grey[300]),
            const SizedBox(height: 16),
            Text(
              'No messages yet',
              style: TextStyle(fontSize: 16, color: Colors.grey[600]),
            ),
            const SizedBox(height: 8),
            Text(
              'Send the first message to start chatting',
              style: TextStyle(fontSize: 14, color: Colors.grey[500]),
            ),
          ],
        ),
      );
    }

    // Channel exists - show messages using list view
    return ChatMessageListView(
      messages: _messages,
      currentUserId: widget.currentUserId,
      scrollController: _scrollController,
      showSenderNames: false,
    );
  }

  Widget _buildInputArea(ChatTheme theme) {
    final isEnabled = !_isLoadingChannel && !_isSendingFirstMessage;

    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: theme.colors.surface,
        border: Border(
          top: BorderSide(color: theme.colors.border, width: 1),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _messageController,
              enabled: isEnabled,
              decoration: InputDecoration(
                hintText: _channel == null
                    ? 'Send first message...'
                    : 'Type a message...',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide.none,
                ),
                filled: true,
                fillColor: theme.colors.inputBackground,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
              ),
              textInputAction: TextInputAction.send,
              onSubmitted: isEnabled ? (_) => _handleSendMessage() : null,
            ),
          ),
          const SizedBox(width: 8),
          IconButton(
            onPressed: isEnabled ? _handleSendMessage : null,
            icon: _isSendingFirstMessage
                ? const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Icon(
                    Icons.send,
                    color: isEnabled ? theme.colors.primary : Colors.grey,
                  ),
          ),
        ],
      ),
    );
  }
}
