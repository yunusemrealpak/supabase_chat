import 'package:flutter/material.dart';
import '../../theme/chat_theme.dart';

/// Typing indicator widget showing animated dots.
///
/// Displays when users are typing in a channel.
/// Example: "Ahmet is typing..."
class ChatTypingIndicator extends StatefulWidget {
  /// List of user names who are currently typing.
  final List<String> typingUsers;

  /// Show user names or just "typing..."
  final bool showUserNames;

  /// Maximum number of user names to show before "and X others"
  final int maxVisibleUsers;

  const ChatTypingIndicator({
    super.key,
    required this.typingUsers,
    this.showUserNames = true,
    this.maxVisibleUsers = 3,
  });

  @override
  State<ChatTypingIndicator> createState() => _ChatTypingIndicatorState();
}

class _ChatTypingIndicatorState extends State<ChatTypingIndicator>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1400),
      vsync: this,
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String _buildTypingText() {
    if (widget.typingUsers.isEmpty) return '';
    if (!widget.showUserNames) return 'Typing...';

    final count = widget.typingUsers.length;
    if (count == 1) {
      return '${widget.typingUsers[0]} is typing...';
    } else if (count <= widget.maxVisibleUsers) {
      final names = widget.typingUsers.sublist(0, count - 1).join(', ');
      return '$names and ${widget.typingUsers.last} are typing...';
    } else {
      final visible = widget.typingUsers.sublist(0, widget.maxVisibleUsers).join(', ');
      final remaining = count - widget.maxVisibleUsers;
      return '$visible and $remaining others are typing...';
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.typingUsers.isEmpty) {
      return const SizedBox.shrink();
    }

    final theme = ChatTheme.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          // Animated dots
          _AnimatedDots(controller: _controller, theme: theme),
          const SizedBox(width: 8),
          // Typing text
          Expanded(
            child: Text(
              _buildTypingText(),
              style: theme.textStyles.typingText,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

/// Animated three-dot indicator.
class _AnimatedDots extends StatelessWidget {
  final AnimationController controller;
  final ChatTheme theme;

  const _AnimatedDots({
    required this.controller,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 40,
      height: 20,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: List.generate(3, (index) {
          final delay = index * 0.2;
          return AnimatedBuilder(
            animation: controller,
            builder: (context, child) {
              final value = ((controller.value - delay) % 1.0);
              final scale = value < 0.5
                  ? 1.0 + (value * 2) * 0.5
                  : 1.5 - ((value - 0.5) * 2) * 0.5;

              return Transform.scale(
                scale: scale,
                child: Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: theme.colors.primary.withValues(alpha: 0.7),
                    shape: BoxShape.circle,
                  ),
                ),
              );
            },
          );
        }),
      ),
    );
  }
}
