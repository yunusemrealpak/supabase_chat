import 'package:flutter/material.dart';
import '../../theme/chat_theme.dart';

/// Badge displaying unread message count.
///
/// Shows a colored circle with number when count > 0.
/// Displays "99+" for counts over 99.
class ChatUnreadBadge extends StatelessWidget {
  /// Number of unread messages.
  final int count;

  /// Badge size (diameter).
  final double size;

  /// Background color (optional, uses theme default).
  final Color? backgroundColor;

  /// Text color (optional, uses theme default).
  final Color? textColor;

  /// Whether to show badge even when count is 0.
  final bool showZero;

  const ChatUnreadBadge({
    super.key,
    required this.count,
    this.size = 20,
    this.backgroundColor,
    this.textColor,
    this.showZero = false,
  });

  @override
  Widget build(BuildContext context) {
    if (count == 0 && !showZero) {
      return const SizedBox.shrink();
    }

    final theme = ChatTheme.of(context);
    final displayText = count > 99 ? '99+' : count.toString();

    return Container(
      constraints: BoxConstraints(minWidth: size, minHeight: size),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: backgroundColor ?? theme.colors.primary,
        borderRadius: BorderRadius.circular(size / 2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Center(
        child: Text(
          displayText,
          style: theme.textStyles.unreadBadge.copyWith(
            color: textColor ?? Colors.white,
            fontSize: size * 0.5,
          ),
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}
