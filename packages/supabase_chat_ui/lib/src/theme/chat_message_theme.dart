import 'package:flutter/material.dart';

/// Theme data for message bubbles and message-related UI.
///
/// Controls the appearance of message bubbles, attachments, reactions, etc.
class ChatMessageTheme {
  // Message Bubble
  final Color messageBubbleColor;
  final Color messageBubbleColorOwn;
  final BorderRadius messageBubbleRadius;
  final EdgeInsets messagePadding;
  final double maxBubbleWidth;

  // Borders & Shadows
  final BoxBorder? messageBorder;
  final List<BoxShadow>? messageShadow;

  // Reactions
  final Color reactionBackgroundColor;
  final Color reactionBorderColor;
  final BorderRadius reactionRadius;
  final double reactionSize;

  // Attachments
  final Color attachmentBackgroundColor;
  final BorderRadius attachmentRadius;
  final double attachmentMaxWidth;
  final double attachmentMaxHeight;

  // Reply/Quote
  final Color replyBackgroundColor;
  final Color replyBorderColor;
  final double replyBorderWidth;

  // Voice Message
  final Color voiceWaveformColor;
  final Color voicePlayButtonColor;
  final BorderRadius voiceMessageRadius;

  // Link Preview
  final Color linkPreviewBackgroundColor;
  final BorderRadius linkPreviewRadius;

  // Spacing
  final double messageBubbleSpacing;
  final double messageGroupSpacing;

  const ChatMessageTheme({
    required this.messageBubbleColor,
    required this.messageBubbleColorOwn,
    this.messageBubbleRadius = const BorderRadius.all(Radius.circular(16)),
    this.messagePadding = const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    this.maxBubbleWidth = 0.75, // 75% of screen width
    this.messageBorder,
    this.messageShadow,
    required this.reactionBackgroundColor,
    required this.reactionBorderColor,
    this.reactionRadius = const BorderRadius.all(Radius.circular(12)),
    this.reactionSize = 32,
    required this.attachmentBackgroundColor,
    this.attachmentRadius = const BorderRadius.all(Radius.circular(12)),
    this.attachmentMaxWidth = 280,
    this.attachmentMaxHeight = 400,
    required this.replyBackgroundColor,
    required this.replyBorderColor,
    this.replyBorderWidth = 3,
    required this.voiceWaveformColor,
    required this.voicePlayButtonColor,
    this.voiceMessageRadius = const BorderRadius.all(Radius.circular(20)),
    required this.linkPreviewBackgroundColor,
    this.linkPreviewRadius = const BorderRadius.all(Radius.circular(8)),
    this.messageBubbleSpacing = 4,
    this.messageGroupSpacing = 12,
  });

  /// Light theme message styles.
  factory ChatMessageTheme.light() => ChatMessageTheme(
        messageBubbleColor: const Color(0xFFF0F0F0),
        messageBubbleColorOwn: const Color(0xFF007AFF),
        messageShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 4,
            offset: const Offset(0, 1),
          ),
        ],
        reactionBackgroundColor: const Color(0xFFFFFFFF),
        reactionBorderColor: const Color(0xFFE0E0E0),
        attachmentBackgroundColor: const Color(0xFFF5F5F5),
        replyBackgroundColor: const Color(0xFFF5F5F5),
        replyBorderColor: const Color(0xFF007AFF),
        voiceWaveformColor: const Color(0xFF007AFF),
        voicePlayButtonColor: const Color(0xFF007AFF),
        linkPreviewBackgroundColor: const Color(0xFFF5F5F5),
      );

  /// Dark theme message styles.
  factory ChatMessageTheme.dark() => ChatMessageTheme(
        messageBubbleColor: const Color(0xFF2C2C2E),
        messageBubbleColorOwn: const Color(0xFF0A84FF),
        messageShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.2),
            blurRadius: 4,
            offset: const Offset(0, 1),
          ),
        ],
        reactionBackgroundColor: const Color(0xFF1C1C1E),
        reactionBorderColor: const Color(0xFF3A3A3C),
        attachmentBackgroundColor: const Color(0xFF1C1C1E),
        replyBackgroundColor: const Color(0xFF1C1C1E),
        replyBorderColor: const Color(0xFF0A84FF),
        voiceWaveformColor: const Color(0xFF0A84FF),
        voicePlayButtonColor: const Color(0xFF0A84FF),
        linkPreviewBackgroundColor: const Color(0xFF1C1C1E),
      );

  /// Create a copy with modified values.
  ChatMessageTheme copyWith({
    Color? messageBubbleColor,
    Color? messageBubbleColorOwn,
    BorderRadius? messageBubbleRadius,
    EdgeInsets? messagePadding,
    double? maxBubbleWidth,
    BoxBorder? messageBorder,
    List<BoxShadow>? messageShadow,
    Color? reactionBackgroundColor,
    Color? reactionBorderColor,
    BorderRadius? reactionRadius,
    double? reactionSize,
    Color? attachmentBackgroundColor,
    BorderRadius? attachmentRadius,
    double? attachmentMaxWidth,
    double? attachmentMaxHeight,
    Color? replyBackgroundColor,
    Color? replyBorderColor,
    double? replyBorderWidth,
    Color? voiceWaveformColor,
    Color? voicePlayButtonColor,
    BorderRadius? voiceMessageRadius,
    Color? linkPreviewBackgroundColor,
    BorderRadius? linkPreviewRadius,
    double? messageBubbleSpacing,
    double? messageGroupSpacing,
  }) {
    return ChatMessageTheme(
      messageBubbleColor: messageBubbleColor ?? this.messageBubbleColor,
      messageBubbleColorOwn: messageBubbleColorOwn ?? this.messageBubbleColorOwn,
      messageBubbleRadius: messageBubbleRadius ?? this.messageBubbleRadius,
      messagePadding: messagePadding ?? this.messagePadding,
      maxBubbleWidth: maxBubbleWidth ?? this.maxBubbleWidth,
      messageBorder: messageBorder ?? this.messageBorder,
      messageShadow: messageShadow ?? this.messageShadow,
      reactionBackgroundColor: reactionBackgroundColor ?? this.reactionBackgroundColor,
      reactionBorderColor: reactionBorderColor ?? this.reactionBorderColor,
      reactionRadius: reactionRadius ?? this.reactionRadius,
      reactionSize: reactionSize ?? this.reactionSize,
      attachmentBackgroundColor: attachmentBackgroundColor ?? this.attachmentBackgroundColor,
      attachmentRadius: attachmentRadius ?? this.attachmentRadius,
      attachmentMaxWidth: attachmentMaxWidth ?? this.attachmentMaxWidth,
      attachmentMaxHeight: attachmentMaxHeight ?? this.attachmentMaxHeight,
      replyBackgroundColor: replyBackgroundColor ?? this.replyBackgroundColor,
      replyBorderColor: replyBorderColor ?? this.replyBorderColor,
      replyBorderWidth: replyBorderWidth ?? this.replyBorderWidth,
      voiceWaveformColor: voiceWaveformColor ?? this.voiceWaveformColor,
      voicePlayButtonColor: voicePlayButtonColor ?? this.voicePlayButtonColor,
      voiceMessageRadius: voiceMessageRadius ?? this.voiceMessageRadius,
      linkPreviewBackgroundColor: linkPreviewBackgroundColor ?? this.linkPreviewBackgroundColor,
      linkPreviewRadius: linkPreviewRadius ?? this.linkPreviewRadius,
      messageBubbleSpacing: messageBubbleSpacing ?? this.messageBubbleSpacing,
      messageGroupSpacing: messageGroupSpacing ?? this.messageGroupSpacing,
    );
  }
}
