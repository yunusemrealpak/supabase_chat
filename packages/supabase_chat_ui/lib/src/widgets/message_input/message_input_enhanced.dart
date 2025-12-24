import 'package:flutter/material.dart';
import 'package:supabase_chat_sdk/supabase_chat_sdk.dart';
import '../../theme/chat_theme.dart';
import '../../theme/platform_adaptive.dart';
import '../attachments/voice_message_recorder.dart';

class ChatMessageInputEnhanced extends StatefulWidget {
  final void Function(String text)? onSendMessage;
  final void Function(List<String> filePaths)? onSendAttachments;
  final VoidCallback? onPickImage;
  final VoidCallback? onPickFile;
  final VoidCallback? onPickVideo;
  final Message? replyingTo;
  final VoidCallback? onCancelReply;
  final Message? editingMessage;
  final VoidCallback? onCancelEdit;
  final bool enabled;
  final String? hint;

  const ChatMessageInputEnhanced({
    super.key,
    this.onSendMessage,
    this.onSendAttachments,
    this.onPickImage,
    this.onPickFile,
    this.onPickVideo,
    this.replyingTo,
    this.onCancelReply,
    this.editingMessage,
    this.onCancelEdit,
    this.enabled = true,
    this.hint,
  });

  @override
  State<ChatMessageInputEnhanced> createState() => _ChatMessageInputEnhancedState();
}

class _ChatMessageInputEnhancedState extends State<ChatMessageInputEnhanced> {
  late final TextEditingController _controller;
  final FocusNode _focusNode = FocusNode();
  bool _hasText = false;
  bool _isRecordingVoice = false;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.editingMessage?.content);
    _controller.addListener(_onTextChanged);
  }

  @override
  void didUpdateWidget(ChatMessageInputEnhanced oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.editingMessage != oldWidget.editingMessage) {
      _controller.text = widget.editingMessage?.content ?? '';
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _onTextChanged() {
    setState(() {
      _hasText = _controller.text.trim().isNotEmpty;
    });
  }

  void _onSend() {
    final text = _controller.text.trim();
    if (text.isEmpty) return;

    widget.onSendMessage?.call(text);
    _controller.clear();
    _focusNode.requestFocus();
  }

  void _showAttachmentPicker() {
    showModalBottomSheet(
      context: context,
      builder: (context) => _AttachmentPicker(
        onPickImage: () {
          Navigator.pop(context);
          widget.onPickImage?.call();
        },
        onPickVideo: () {
          Navigator.pop(context);
          widget.onPickVideo?.call();
        },
        onPickFile: () {
          Navigator.pop(context);
          widget.onPickFile?.call();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = ChatTheme.of(context);

    return Container(
      decoration: BoxDecoration(
        color: theme.colors.surface,
        border: Border(
          top: BorderSide(color: theme.colors.border, width: 0.5),
        ),
      ),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (widget.replyingTo != null || widget.editingMessage != null)
              _buildContextBar(theme),

            Padding(
              padding: const EdgeInsets.all(8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  if (!_isRecordingVoice) ...[
                    AdaptiveIconButton(
                      onPressed: widget.enabled ? _showAttachmentPicker : null,
                      icon: Icons.add_circle_outline,
                      color: theme.colors.primary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Container(
                        constraints: const BoxConstraints(maxHeight: 120),
                        decoration: BoxDecoration(
                          color: theme.colors.background,
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(color: theme.colors.border),
                        ),
                        child: TextField(
                          controller: _controller,
                          focusNode: _focusNode,
                          enabled: widget.enabled,
                          maxLines: null,
                          textInputAction: TextInputAction.newline,
                          style: theme.textStyles.inputText,
                          decoration: InputDecoration(
                            hintText: widget.hint ?? 'Type a message...',
                            hintStyle: theme.textStyles.inputHint,
                            border: InputBorder.none,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 10,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],

                  if (_isRecordingVoice)
                    Expanded(
                      child: ChatVoiceMessageRecorder(
                        isRecording: _isRecordingVoice,
                        onStartRecording: () {
                          setState(() => _isRecordingVoice = true);
                        },
                        onSendRecording: (duration) {
                          setState(() => _isRecordingVoice = false);
                        },
                        onCancelRecording: () {
                          setState(() => _isRecordingVoice = false);
                        },
                      ),
                    ),

                  if (!_isRecordingVoice)
                    _hasText
                        ? Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: theme.colors.primary,
                              shape: BoxShape.circle,
                            ),
                            child: IconButton(
                              onPressed: widget.enabled ? _onSend : null,
                              icon: const Icon(Icons.send, size: 20),
                              color: Colors.white,
                              padding: EdgeInsets.zero,
                            ),
                          )
                        : AdaptiveIconButton(
                            onPressed: widget.enabled
                                ? () => setState(() => _isRecordingVoice = true)
                                : null,
                            icon: Icons.mic,
                            color: theme.colors.primary,
                          ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContextBar(ChatTheme theme) {
    final isEditing = widget.editingMessage != null;
    final message = isEditing ? widget.editingMessage! : widget.replyingTo!;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: theme.messageTheme.replyBackgroundColor,
        border: Border(
          left: BorderSide(
            color: isEditing ? theme.colors.warning : theme.colors.primary,
            width: 3,
          ),
        ),
      ),
      child: Row(
        children: [
          Icon(
            isEditing ? Icons.edit : Icons.reply,
            size: 20,
            color: isEditing ? theme.colors.warning : theme.colors.primary,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  isEditing ? 'Editing message' : 'Replying to',
                  style: theme.textStyles.senderName.copyWith(
                    color: isEditing ? theme.colors.warning : theme.colors.primary,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  message.content ?? 'Attachment',
                  style: theme.textStyles.messageText.copyWith(fontSize: 13),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: isEditing ? widget.onCancelEdit : widget.onCancelReply,
            icon: const Icon(Icons.close, size: 20),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
          ),
        ],
      ),
    );
  }
}

class _AttachmentPicker extends StatelessWidget {
  final VoidCallback? onPickImage;
  final VoidCallback? onPickVideo;
  final VoidCallback? onPickFile;

  const _AttachmentPicker({
    this.onPickImage,
    this.onPickVideo,
    this.onPickFile,
  });

  @override
  Widget build(BuildContext context) {
    final theme = ChatTheme.of(context);

    return Container(
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('Send attachment', style: theme.textStyles.sectionHeader),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _AttachmentOption(
                icon: Icons.photo,
                label: 'Photo',
                color: Colors.blue,
                onTap: onPickImage,
              ),
              _AttachmentOption(
                icon: Icons.videocam,
                label: 'Video',
                color: Colors.red,
                onTap: onPickVideo,
              ),
              _AttachmentOption(
                icon: Icons.attach_file,
                label: 'File',
                color: Colors.green,
                onTap: onPickFile,
              ),
            ],
          ),
          SizedBox(height: MediaQuery.of(context).padding.bottom + 16),
        ],
      ),
    );
  }
}

class _AttachmentOption extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback? onTap;

  const _AttachmentOption({
    required this.icon,
    required this.label,
    required this.color,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = ChatTheme.of(context);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: 80,
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Column(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 28),
            ),
            const SizedBox(height: 8),
            Text(label, style: theme.textStyles.channelSubtitle),
          ],
        ),
      ),
    );
  }
}
