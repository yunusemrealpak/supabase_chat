import 'package:flutter/material.dart';
import 'chat_avatar_theme.dart';
import 'chat_colors.dart';
import 'chat_message_theme.dart';
import 'chat_text_styles.dart';

/// Comprehensive theme data for all chat UI components.
///
/// Use [ChatTheme.of] to access the current theme in widgets.
/// Wrap your app or chat section with [ChatThemeProvider] to customize.
///
/// Example:
/// ```dart
/// ChatThemeProvider(
///   theme: ChatTheme.light(),
///   child: ChatScreen(...),
/// )
/// ```
class ChatTheme {
  /// Color palette for the theme.
  final ChatColors colors;

  /// Text styles for all components.
  final ChatTextStyles textStyles;

  /// Message-specific theming.
  final ChatMessageTheme messageTheme;

  /// Avatar-specific theming.
  final ChatAvatarTheme avatarTheme;

  // Additional UI properties
  final double screenPadding;
  final Duration animationDuration;
  final Curve animationCurve;

  const ChatTheme({
    required this.colors,
    required this.textStyles,
    required this.messageTheme,
    required this.avatarTheme,
    this.screenPadding = 16.0,
    this.animationDuration = const Duration(milliseconds: 200),
    this.animationCurve = Curves.easeInOut,
  });

  /// Light theme preset with Material Design colors.
  factory ChatTheme.light() => ChatTheme(
        colors: ChatColors.light(),
        textStyles: ChatTextStyles.light(),
        messageTheme: ChatMessageTheme.light(),
        avatarTheme: ChatAvatarTheme.light(),
      );

  /// Dark theme preset with Material Design colors.
  factory ChatTheme.dark() => ChatTheme(
        colors: ChatColors.dark(),
        textStyles: ChatTextStyles.dark(),
        messageTheme: ChatMessageTheme.dark(),
        avatarTheme: ChatAvatarTheme.dark(),
      );

  /// Get the current [ChatTheme] from context.
  ///
  /// Returns default light theme if no provider is found.
  static ChatTheme of(BuildContext context) {
    final provider = context.dependOnInheritedWidgetOfExactType<ChatThemeProvider>();
    return provider?.theme ?? ChatTheme.light();
  }

  /// Create a copy with modified values.
  ChatTheme copyWith({
    ChatColors? colors,
    ChatTextStyles? textStyles,
    ChatMessageTheme? messageTheme,
    ChatAvatarTheme? avatarTheme,
    double? screenPadding,
    Duration? animationDuration,
    Curve? animationCurve,
  }) {
    return ChatTheme(
      colors: colors ?? this.colors,
      textStyles: textStyles ?? this.textStyles,
      messageTheme: messageTheme ?? this.messageTheme,
      avatarTheme: avatarTheme ?? this.avatarTheme,
      screenPadding: screenPadding ?? this.screenPadding,
      animationDuration: animationDuration ?? this.animationDuration,
      animationCurve: animationCurve ?? this.animationCurve,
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
