import 'package:flutter/material.dart';
import 'chat_colors.dart';

/// Theme data for chat UI components.
///
/// Use [ChatTheme.of] to access the current theme in widgets.
/// Wrap your app or chat section with [ChatThemeProvider] to customize.
class ChatTheme {
  final ChatColors colors;
  final TextStyle? channelTitleStyle;
  final TextStyle? channelSubtitleStyle;
  final TextStyle? messageTextStyle;
  final TextStyle? timestampStyle;
  final TextStyle? senderNameStyle;
  final BorderRadius messageBubbleRadius;
  final EdgeInsets messagePadding;
  final double avatarSize;
  final double avatarRadius;

  const ChatTheme({
    this.colors = const ChatColors(),
    this.channelTitleStyle,
    this.channelSubtitleStyle,
    this.messageTextStyle,
    this.timestampStyle,
    this.senderNameStyle,
    this.messageBubbleRadius = const BorderRadius.all(Radius.circular(16)),
    this.messagePadding = const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    this.avatarSize = 40,
    this.avatarRadius = 20,
  });

  /// Light theme preset.
  factory ChatTheme.light() => const ChatTheme(
        colors: ChatColors.light(),
      );

  /// Dark theme preset.
  factory ChatTheme.dark() => const ChatTheme(
        colors: ChatColors.dark(),
      );

  /// Get the current [ChatTheme] from context.
  static ChatTheme of(BuildContext context) {
    final provider = context.dependOnInheritedWidgetOfExactType<ChatThemeProvider>();
    return provider?.theme ?? const ChatTheme();
  }

  /// Create a copy with modified values.
  ChatTheme copyWith({
    ChatColors? colors,
    TextStyle? channelTitleStyle,
    TextStyle? channelSubtitleStyle,
    TextStyle? messageTextStyle,
    TextStyle? timestampStyle,
    TextStyle? senderNameStyle,
    BorderRadius? messageBubbleRadius,
    EdgeInsets? messagePadding,
    double? avatarSize,
    double? avatarRadius,
  }) {
    return ChatTheme(
      colors: colors ?? this.colors,
      channelTitleStyle: channelTitleStyle ?? this.channelTitleStyle,
      channelSubtitleStyle: channelSubtitleStyle ?? this.channelSubtitleStyle,
      messageTextStyle: messageTextStyle ?? this.messageTextStyle,
      timestampStyle: timestampStyle ?? this.timestampStyle,
      senderNameStyle: senderNameStyle ?? this.senderNameStyle,
      messageBubbleRadius: messageBubbleRadius ?? this.messageBubbleRadius,
      messagePadding: messagePadding ?? this.messagePadding,
      avatarSize: avatarSize ?? this.avatarSize,
      avatarRadius: avatarRadius ?? this.avatarRadius,
    );
  }
}

/// InheritedWidget for providing [ChatTheme] to descendants.
class ChatThemeProvider extends InheritedWidget {
  final ChatTheme theme;

  const ChatThemeProvider({
    super.key,
    required this.theme,
    required super.child,
  });

  @override
  bool updateShouldNotify(ChatThemeProvider oldWidget) {
    return theme != oldWidget.theme;
  }
}
