import 'package:flutter/material.dart';
import '../../theme/chat_theme.dart';
import '../../theme/platform_adaptive.dart';

/// Platform-adaptive loading indicator with optional message.
class ChatLoadingIndicator extends StatelessWidget {
  /// Loading message to display below indicator.
  final String? message;

  /// Indicator size.
  final double? size;

  /// Indicator color.
  final Color? color;

  const ChatLoadingIndicator({
    super.key,
    this.message,
    this.size,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final theme = ChatTheme.of(context);

    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AdaptiveLoadingIndicator(
            size: size,
            color: color ?? theme.colors.primary,
          ),
          if (message != null) ...[
            const SizedBox(height: 16),
            Text(
              message!,
              style: theme.textStyles.channelSubtitle,
              textAlign: TextAlign.center,
            ),
          ],
        ],
      ),
    );
  }
}
