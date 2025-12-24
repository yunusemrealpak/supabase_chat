import 'package:flutter/material.dart';

/// Theme data for avatar display across chat UI.
///
/// Controls size, shape, borders, and online indicators for avatars.
class ChatAvatarTheme {
  // Size presets
  final double sizeSmall;
  final double sizeMedium;
  final double sizeLarge;

  // Default size (used in most places)
  final double defaultSize;

  // Shape
  final BorderRadius borderRadius;

  // Border
  final BoxBorder? border;
  final Color borderColor;
  final double borderWidth;

  // Online Indicator
  final bool showOnlineIndicator;
  final Color onlineIndicatorColor;
  final Color offlineIndicatorColor;
  final double onlineIndicatorSize;
  final BoxBorder? onlineIndicatorBorder;

  // Placeholder (when no avatar image)
  final Color placeholderBackgroundColor;
  final Color placeholderTextColor;

  // Spacing
  final double spacing; // Spacing between avatar and content

  const ChatAvatarTheme({
    this.sizeSmall = 24,
    this.sizeMedium = 32,
    this.sizeLarge = 48,
    this.defaultSize = 40,
    this.borderRadius = const BorderRadius.all(Radius.circular(20)),
    this.border,
    required this.borderColor,
    this.borderWidth = 2,
    this.showOnlineIndicator = true,
    required this.onlineIndicatorColor,
    required this.offlineIndicatorColor,
    this.onlineIndicatorSize = 12,
    this.onlineIndicatorBorder,
    required this.placeholderBackgroundColor,
    required this.placeholderTextColor,
    this.spacing = 8,
  });

  /// Light theme avatar styles.
  factory ChatAvatarTheme.light() => ChatAvatarTheme(
        borderColor: const Color(0xFFE0E0E0),
        onlineIndicatorColor: const Color(0xFF34C759),
        offlineIndicatorColor: const Color(0xFF999999),
        onlineIndicatorBorder: Border.all(
          color: const Color(0xFFFFFFFF),
          width: 2,
        ),
        placeholderBackgroundColor: const Color(0xFFE0E0E0),
        placeholderTextColor: const Color(0xFF666666),
      );

  /// Dark theme avatar styles.
  factory ChatAvatarTheme.dark() => ChatAvatarTheme(
        borderColor: const Color(0xFF3A3A3C),
        onlineIndicatorColor: const Color(0xFF32D74B),
        offlineIndicatorColor: const Color(0xFF777777),
        onlineIndicatorBorder: Border.all(
          color: const Color(0xFF000000),
          width: 2,
        ),
        placeholderBackgroundColor: const Color(0xFF3A3A3C),
        placeholderTextColor: const Color(0xFFAAAAAA),
      );

  /// Create a copy with modified values.
  ChatAvatarTheme copyWith({
    double? sizeSmall,
    double? sizeMedium,
    double? sizeLarge,
    double? defaultSize,
    BorderRadius? borderRadius,
    BoxBorder? border,
    Color? borderColor,
    double? borderWidth,
    bool? showOnlineIndicator,
    Color? onlineIndicatorColor,
    Color? offlineIndicatorColor,
    double? onlineIndicatorSize,
    BoxBorder? onlineIndicatorBorder,
    Color? placeholderBackgroundColor,
    Color? placeholderTextColor,
    double? spacing,
  }) {
    return ChatAvatarTheme(
      sizeSmall: sizeSmall ?? this.sizeSmall,
      sizeMedium: sizeMedium ?? this.sizeMedium,
      sizeLarge: sizeLarge ?? this.sizeLarge,
      defaultSize: defaultSize ?? this.defaultSize,
      borderRadius: borderRadius ?? this.borderRadius,
      border: border ?? this.border,
      borderColor: borderColor ?? this.borderColor,
      borderWidth: borderWidth ?? this.borderWidth,
      showOnlineIndicator: showOnlineIndicator ?? this.showOnlineIndicator,
      onlineIndicatorColor: onlineIndicatorColor ?? this.onlineIndicatorColor,
      offlineIndicatorColor: offlineIndicatorColor ?? this.offlineIndicatorColor,
      onlineIndicatorSize: onlineIndicatorSize ?? this.onlineIndicatorSize,
      onlineIndicatorBorder: onlineIndicatorBorder ?? this.onlineIndicatorBorder,
      placeholderBackgroundColor: placeholderBackgroundColor ?? this.placeholderBackgroundColor,
      placeholderTextColor: placeholderTextColor ?? this.placeholderTextColor,
      spacing: spacing ?? this.spacing,
    );
  }
}
