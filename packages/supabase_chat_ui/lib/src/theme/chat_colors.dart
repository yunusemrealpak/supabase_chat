import 'package:flutter/material.dart';

/// Color palette for chat UI components.
class ChatColors {
  /// Primary accent color.
  final Color primary;

  /// Background color for sent message bubbles.
  final Color sentMessageBackground;

  /// Text color for sent messages.
  final Color sentMessageText;

  /// Background color for received message bubbles.
  final Color receivedMessageBackground;

  /// Text color for received messages.
  final Color receivedMessageText;

  /// Background color for the message input area.
  final Color inputBackground;

  /// Border color for the message input.
  final Color inputBorder;

  /// Color for timestamps and secondary text.
  final Color timestamp;

  /// Color for online status indicator.
  final Color onlineIndicator;

  /// Color for offline status indicator.
  final Color offlineIndicator;

  /// Color for unread message badge.
  final Color unreadBadge;

  /// Background color for channel list items.
  final Color channelBackground;

  /// Divider color.
  final Color divider;

  const ChatColors({
    this.primary = const Color(0xFF6366F1),
    this.sentMessageBackground = const Color(0xFF6366F1),
    this.sentMessageText = Colors.white,
    this.receivedMessageBackground = const Color(0xFFF3F4F6),
    this.receivedMessageText = const Color(0xFF1F2937),
    this.inputBackground = Colors.white,
    this.inputBorder = const Color(0xFFE5E7EB),
    this.timestamp = const Color(0xFF9CA3AF),
    this.onlineIndicator = const Color(0xFF22C55E),
    this.offlineIndicator = const Color(0xFF9CA3AF),
    this.unreadBadge = const Color(0xFFEF4444),
    this.channelBackground = Colors.white,
    this.divider = const Color(0xFFE5E7EB),
  });

  /// Light theme colors.
  const ChatColors.light()
      : primary = const Color(0xFF6366F1),
        sentMessageBackground = const Color(0xFF6366F1),
        sentMessageText = Colors.white,
        receivedMessageBackground = const Color(0xFFF3F4F6),
        receivedMessageText = const Color(0xFF1F2937),
        inputBackground = Colors.white,
        inputBorder = const Color(0xFFE5E7EB),
        timestamp = const Color(0xFF9CA3AF),
        onlineIndicator = const Color(0xFF22C55E),
        offlineIndicator = const Color(0xFF9CA3AF),
        unreadBadge = const Color(0xFFEF4444),
        channelBackground = Colors.white,
        divider = const Color(0xFFE5E7EB);

  /// Dark theme colors.
  const ChatColors.dark()
      : primary = const Color(0xFF818CF8),
        sentMessageBackground = const Color(0xFF6366F1),
        sentMessageText = Colors.white,
        receivedMessageBackground = const Color(0xFF374151),
        receivedMessageText = const Color(0xFFF9FAFB),
        inputBackground = const Color(0xFF1F2937),
        inputBorder = const Color(0xFF374151),
        timestamp = const Color(0xFF9CA3AF),
        onlineIndicator = const Color(0xFF22C55E),
        offlineIndicator = const Color(0xFF6B7280),
        unreadBadge = const Color(0xFFEF4444),
        channelBackground = const Color(0xFF111827),
        divider = const Color(0xFF374151);

  ChatColors copyWith({
    Color? primary,
    Color? sentMessageBackground,
    Color? sentMessageText,
    Color? receivedMessageBackground,
    Color? receivedMessageText,
    Color? inputBackground,
    Color? inputBorder,
    Color? timestamp,
    Color? onlineIndicator,
    Color? offlineIndicator,
    Color? unreadBadge,
    Color? channelBackground,
    Color? divider,
  }) {
    return ChatColors(
      primary: primary ?? this.primary,
      sentMessageBackground: sentMessageBackground ?? this.sentMessageBackground,
      sentMessageText: sentMessageText ?? this.sentMessageText,
      receivedMessageBackground: receivedMessageBackground ?? this.receivedMessageBackground,
      receivedMessageText: receivedMessageText ?? this.receivedMessageText,
      inputBackground: inputBackground ?? this.inputBackground,
      inputBorder: inputBorder ?? this.inputBorder,
      timestamp: timestamp ?? this.timestamp,
      onlineIndicator: onlineIndicator ?? this.onlineIndicator,
      offlineIndicator: offlineIndicator ?? this.offlineIndicator,
      unreadBadge: unreadBadge ?? this.unreadBadge,
      channelBackground: channelBackground ?? this.channelBackground,
      divider: divider ?? this.divider,
    );
  }
}
