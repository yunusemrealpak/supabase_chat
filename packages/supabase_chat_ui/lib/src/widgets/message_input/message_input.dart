import 'package:flutter/material.dart';
import '../../theme/chat_theme.dart';

/// A message input widget with text field and action buttons.
///
/// Supports text input, attachments, and emoji picker integration.
class ChatMessageInput extends StatefulWidget {
  /// Called when the send button is pressed.
  final void Function(String text)? onSend;

  /// Called when the attachment button is pressed.
  final VoidCallback? onAttachmentPressed;

  /// Called when the text changes.
  final void Function(String text)? onTextChanged;

  /// Placeholder text for the input field.
  final String? placeholder;

  /// Whether the input is enabled.
  final bool enabled;

  /// Whether to show the attachment button.
  final bool showAttachmentButton;

  /// Whether to show the emoji button.
  final bool showEmojiButton;

  /// Called when the emoji button is pressed.
  final VoidCallback? onEmojiPressed;

  /// Text controller for the input field.
  final TextEditingController? controller;

  /// Focus node for the input field.
  final FocusNode? focusNode;

  /// Maximum lines for the text field.
  final int maxLines;

  /// Minimum lines for the text field.
  final int minLines;

  /// Custom send button builder.
  final Widget Function(BuildContext context, VoidCallback? onPressed)?
      sendButtonBuilder;

  /// Custom attachment button builder.
  final Widget Function(BuildContext context, VoidCallback? onPressed)?
      attachmentButtonBuilder;

  const ChatMessageInput({
    super.key,
    this.onSend,
    this.onAttachmentPressed,
    this.onTextChanged,
    this.placeholder,
    this.enabled = true,
    this.showAttachmentButton = true,
    this.showEmojiButton = false,
    this.onEmojiPressed,
    this.controller,
    this.focusNode,
    this.maxLines = 5,
    this.minLines = 1,
    this.sendButtonBuilder,
    this.attachmentButtonBuilder,
  });

  @override
  State<ChatMessageInput> createState() => _ChatMessageInputState();
}

class _ChatMessageInputState extends State<ChatMessageInput> {
  late TextEditingController _controller;
  late FocusNode _focusNode;
  bool _hasText = false;

  @override
  void initState() {
    super.initState();
    _controller = widget.controller ?? TextEditingController();
    _focusNode = widget.focusNode ?? FocusNode();
    _controller.addListener(_onTextChanged);
    _hasText = _controller.text.isNotEmpty;
  }

  @override
  void dispose() {
    if (widget.controller == null) {
      _controller.dispose();
    }
    if (widget.focusNode == null) {
      _focusNode.dispose();
    }
    super.dispose();
  }

  void _onTextChanged() {
    final hasText = _controller.text.trim().isNotEmpty;
    if (hasText != _hasText) {
      setState(() => _hasText = hasText);
    }
    widget.onTextChanged?.call(_controller.text);
  }

  void _handleSend() {
    final text = _controller.text.trim();
    if (text.isEmpty) return;

    widget.onSend?.call(text);
    _controller.clear();
    _focusNode.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final theme = ChatTheme.of(context);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      decoration: BoxDecoration(
        color: theme.colors.inputBackground,
        border: Border(
          top: BorderSide(color: theme.colors.inputBorder),
        ),
      ),
      child: SafeArea(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            if (widget.showAttachmentButton)
              widget.attachmentButtonBuilder?.call(
                    context,
                    widget.enabled ? widget.onAttachmentPressed : null,
                  ) ??
                  IconButton(
                    onPressed: widget.enabled ? widget.onAttachmentPressed : null,
                    icon: Icon(
                      Icons.attach_file,
                      color: theme.colors.primary,
                    ),
                  ),
            if (widget.showEmojiButton)
              IconButton(
                onPressed: widget.enabled ? widget.onEmojiPressed : null,
                icon: Icon(
                  Icons.emoji_emotions_outlined,
                  color: theme.colors.primary,
                ),
              ),
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: theme.colors.channelBackground,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: theme.colors.inputBorder),
                ),
                child: TextField(
                  controller: _controller,
                  focusNode: _focusNode,
                  enabled: widget.enabled,
                  maxLines: widget.maxLines,
                  minLines: widget.minLines,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    hintText: widget.placeholder ?? 'Type a message...',
                    hintStyle: TextStyle(color: theme.colors.timestamp),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                  ),
                  onSubmitted: (_) => _handleSend(),
                ),
              ),
            ),
            const SizedBox(width: 8),
            widget.sendButtonBuilder?.call(
                  context,
                  widget.enabled && _hasText ? _handleSend : null,
                ) ??
                Container(
                  decoration: BoxDecoration(
                    color: _hasText && widget.enabled
                        ? theme.colors.primary
                        : theme.colors.inputBorder,
                    shape: BoxShape.circle,
                  ),
                  child: IconButton(
                    onPressed: widget.enabled && _hasText ? _handleSend : null,
                    icon: const Icon(
                      Icons.send,
                      color: Colors.white,
                    ),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}
