import 'package:flutter/material.dart';

/// Typography styles for chat UI components.
///
/// Provides consistent text styling across all chat components.
/// Can be customized per theme (light/dark).
class ChatTextStyles {
  // Channel List
  final TextStyle channelTitle;
  final TextStyle channelSubtitle;
  final TextStyle channelTimestamp;
  final TextStyle unreadBadge;

  // Messages
  final TextStyle messageText;
  final TextStyle messageTextOwn;
  final TextStyle senderName;
  final TextStyle messageTimestamp;
  final TextStyle messageEdited;
  final TextStyle messageDeleted;

  // Message Input
  final TextStyle inputText;
  final TextStyle inputHint;

  // Typing Indicator
  final TextStyle typingText;

  // Date Separator
  final TextStyle dateSeparator;

  // Reactions
  final TextStyle reactionCount;

  // Channel Info
  final TextStyle channelInfoTitle;
  final TextStyle channelInfoSubtitle;
  final TextStyle sectionHeader;

  // Common
  final TextStyle buttonText;
  final TextStyle linkText;

  const ChatTextStyles({
    required this.channelTitle,
    required this.channelSubtitle,
    required this.channelTimestamp,
    required this.unreadBadge,
    required this.messageText,
    required this.messageTextOwn,
    required this.senderName,
    required this.messageTimestamp,
    required this.messageEdited,
    required this.messageDeleted,
    required this.inputText,
    required this.inputHint,
    required this.typingText,
    required this.dateSeparator,
    required this.reactionCount,
    required this.channelInfoTitle,
    required this.channelInfoSubtitle,
    required this.sectionHeader,
    required this.buttonText,
    required this.linkText,
  });

  /// Light theme text styles.
  factory ChatTextStyles.light() => ChatTextStyles(
        channelTitle: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: Color(0xFF000000),
        ),
        channelSubtitle: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w400,
          color: Color(0xFF666666),
        ),
        channelTimestamp: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w400,
          color: Color(0xFF999999),
        ),
        unreadBadge: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: Color(0xFFFFFFFF),
        ),
        messageText: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w400,
          color: Color(0xFF000000),
          height: 1.4,
        ),
        messageTextOwn: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w400,
          color: Color(0xFFFFFFFF),
          height: 1.4,
        ),
        senderName: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: Color(0xFF007AFF),
        ),
        messageTimestamp: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w400,
          color: Color(0xFF999999),
        ),
        messageEdited: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w400,
          color: Color(0xFF999999),
          fontStyle: FontStyle.italic,
        ),
        messageDeleted: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w400,
          color: Color(0xFF999999),
          fontStyle: FontStyle.italic,
        ),
        inputText: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w400,
          color: Color(0xFF000000),
        ),
        inputHint: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w400,
          color: Color(0xFF999999),
        ),
        typingText: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w400,
          color: Color(0xFF666666),
          fontStyle: FontStyle.italic,
        ),
        dateSeparator: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: Color(0xFF666666),
        ),
        reactionCount: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: Color(0xFF666666),
        ),
        channelInfoTitle: const TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: Color(0xFF000000),
        ),
        channelInfoSubtitle: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w400,
          color: Color(0xFF666666),
        ),
        sectionHeader: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: Color(0xFF666666),
          letterSpacing: 0.5,
        ),
        buttonText: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w600,
          color: Color(0xFF007AFF),
        ),
        linkText: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w400,
          color: Color(0xFF007AFF),
          decoration: TextDecoration.underline,
        ),
      );

  /// Dark theme text styles.
  factory ChatTextStyles.dark() => ChatTextStyles(
        channelTitle: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: Color(0xFFFFFFFF),
        ),
        channelSubtitle: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w400,
          color: Color(0xFFAAAAAA),
        ),
        channelTimestamp: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w400,
          color: Color(0xFF777777),
        ),
        unreadBadge: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: Color(0xFFFFFFFF),
        ),
        messageText: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w400,
          color: Color(0xFFFFFFFF),
          height: 1.4,
        ),
        messageTextOwn: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w400,
          color: Color(0xFFFFFFFF),
          height: 1.4,
        ),
        senderName: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: Color(0xFF0A84FF),
        ),
        messageTimestamp: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w400,
          color: Color(0xFF777777),
        ),
        messageEdited: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w400,
          color: Color(0xFF777777),
          fontStyle: FontStyle.italic,
        ),
        messageDeleted: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w400,
          color: Color(0xFF777777),
          fontStyle: FontStyle.italic,
        ),
        inputText: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w400,
          color: Color(0xFFFFFFFF),
        ),
        inputHint: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w400,
          color: Color(0xFF777777),
        ),
        typingText: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w400,
          color: Color(0xFFAAAAAA),
          fontStyle: FontStyle.italic,
        ),
        dateSeparator: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: Color(0xFFAAAAAA),
        ),
        reactionCount: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: Color(0xFFAAAAAA),
        ),
        channelInfoTitle: const TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: Color(0xFFFFFFFF),
        ),
        channelInfoSubtitle: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w400,
          color: Color(0xFFAAAAAA),
        ),
        sectionHeader: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: Color(0xFFAAAAAA),
          letterSpacing: 0.5,
        ),
        buttonText: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w600,
          color: Color(0xFF0A84FF),
        ),
        linkText: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w400,
          color: Color(0xFF0A84FF),
          decoration: TextDecoration.underline,
        ),
      );

  /// Create a copy with modified values.
  ChatTextStyles copyWith({
    TextStyle? channelTitle,
    TextStyle? channelSubtitle,
    TextStyle? channelTimestamp,
    TextStyle? unreadBadge,
    TextStyle? messageText,
    TextStyle? messageTextOwn,
    TextStyle? senderName,
    TextStyle? messageTimestamp,
    TextStyle? messageEdited,
    TextStyle? messageDeleted,
    TextStyle? inputText,
    TextStyle? inputHint,
    TextStyle? typingText,
    TextStyle? dateSeparator,
    TextStyle? reactionCount,
    TextStyle? channelInfoTitle,
    TextStyle? channelInfoSubtitle,
    TextStyle? sectionHeader,
    TextStyle? buttonText,
    TextStyle? linkText,
  }) {
    return ChatTextStyles(
      channelTitle: channelTitle ?? this.channelTitle,
      channelSubtitle: channelSubtitle ?? this.channelSubtitle,
      channelTimestamp: channelTimestamp ?? this.channelTimestamp,
      unreadBadge: unreadBadge ?? this.unreadBadge,
      messageText: messageText ?? this.messageText,
      messageTextOwn: messageTextOwn ?? this.messageTextOwn,
      senderName: senderName ?? this.senderName,
      messageTimestamp: messageTimestamp ?? this.messageTimestamp,
      messageEdited: messageEdited ?? this.messageEdited,
      messageDeleted: messageDeleted ?? this.messageDeleted,
      inputText: inputText ?? this.inputText,
      inputHint: inputHint ?? this.inputHint,
      typingText: typingText ?? this.typingText,
      dateSeparator: dateSeparator ?? this.dateSeparator,
      reactionCount: reactionCount ?? this.reactionCount,
      channelInfoTitle: channelInfoTitle ?? this.channelInfoTitle,
      channelInfoSubtitle: channelInfoSubtitle ?? this.channelInfoSubtitle,
      sectionHeader: sectionHeader ?? this.sectionHeader,
      buttonText: buttonText ?? this.buttonText,
      linkText: linkText ?? this.linkText,
    );
  }
}
