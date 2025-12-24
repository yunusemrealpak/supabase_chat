import 'package:flutter/material.dart';
import '../../theme/chat_theme.dart';

/// Online status indicator (small colored circle).
///
/// Displays green for online, gray for offline.
/// Typically positioned over avatar bottom-right.
class ChatOnlineIndicator extends StatelessWidget {
  /// Whether user is online.
  final bool isOnline;

  /// Indicator size (diameter).
  final double size;

  /// Custom online color (optional).
  final Color? onlineColor;

  /// Custom offline color (optional).
  final Color? offlineColor;

  /// Whether to show border around indicator.
  final bool showBorder;

  /// Border color (usually background color for contrast).
  final Color? borderColor;

  /// Border width.
  final double borderWidth;

  const ChatOnlineIndicator({
    super.key,
    required this.isOnline,
    this.size = 12,
    this.onlineColor,
    this.offlineColor,
    this.showBorder = true,
    this.borderColor,
    this.borderWidth = 2,
  });

  @override
  Widget build(BuildContext context) {
    final theme = ChatTheme.of(context);

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: isOnline
            ? (onlineColor ?? theme.avatarTheme.onlineIndicatorColor)
            : (offlineColor ?? theme.avatarTheme.offlineIndicatorColor),
        shape: BoxShape.circle,
        border: showBorder
            ? Border.all(
                color: borderColor ?? theme.colors.background,
                width: borderWidth,
              )
            : null,
      ),
    );
  }
}
