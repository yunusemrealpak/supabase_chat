import 'package:flutter/material.dart';
import '../../theme/chat_theme.dart';

/// Displays list of reactions on a message.
///
/// Shows emoji with count, highlights user's own reactions.
class ChatReactionsList extends StatelessWidget {
  /// Map of emoji to count of reactions.
  final Map<String, int> reactions;

  /// Set of emojis that the current user has reacted with.
  final Set<String> userReactions;

  /// Callback when a reaction is tapped (to toggle it).
  final void Function(String emoji)? onReactionTap;

  /// Maximum number of reactions to show inline.
  final int maxVisible;

  const ChatReactionsList({
    super.key,
    required this.reactions,
    this.userReactions = const {},
    this.onReactionTap,
    this.maxVisible = 6,
  });

  @override
  Widget build(BuildContext context) {
    if (reactions.isEmpty) {
      return const SizedBox.shrink();
    }

    final theme = ChatTheme.of(context);
    final sortedReactions = reactions.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value)); // Sort by count descending

    final visible = sortedReactions.take(maxVisible).toList();
    final remaining = reactions.length - maxVisible;

    return Wrap(
      spacing: 4,
      runSpacing: 4,
      children: [
        ...visible.map((entry) {
          final emoji = entry.key;
          final count = entry.value;
          final isUserReaction = userReactions.contains(emoji);

          return _ReactionChip(
            emoji: emoji,
            count: count,
            isUserReaction: isUserReaction,
            onTap: () => onReactionTap?.call(emoji),
            theme: theme,
          );
        }),
        if (remaining > 0)
          _MoreReactionsChip(
            count: remaining,
            theme: theme,
          ),
      ],
    );
  }
}

/// Individual reaction chip showing emoji and count.
class _ReactionChip extends StatelessWidget {
  final String emoji;
  final int count;
  final bool isUserReaction;
  final VoidCallback? onTap;
  final ChatTheme theme;

  const _ReactionChip({
    required this.emoji,
    required this.count,
    required this.isUserReaction,
    this.onTap,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: theme.animationDuration,
        curve: theme.animationCurve,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: isUserReaction
              ? theme.messageTheme.reactionBackgroundColor
              : theme.colors.surface,
          borderRadius: theme.messageTheme.reactionRadius,
          border: Border.all(
            color: isUserReaction
                ? theme.colors.primary
                : theme.messageTheme.reactionBorderColor,
            width: isUserReaction ? 1.5 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              emoji,
              style: const TextStyle(fontSize: 16),
            ),
            if (count > 1) ...[
              const SizedBox(width: 4),
              Text(
                count.toString(),
                style: theme.textStyles.reactionCount.copyWith(
                  color: isUserReaction
                      ? theme.colors.primary
                      : theme.colors.textSecondary,
                  fontWeight: isUserReaction ? FontWeight.w600 : FontWeight.w500,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// "More reactions" chip shown when there are too many reactions.
class _MoreReactionsChip extends StatelessWidget {
  final int count;
  final ChatTheme theme;

  const _MoreReactionsChip({
    required this.count,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: theme.colors.surface,
        borderRadius: theme.messageTheme.reactionRadius,
        border: Border.all(
          color: theme.messageTheme.reactionBorderColor,
          width: 1,
        ),
      ),
      child: Text(
        '+$count',
        style: theme.textStyles.reactionCount,
      ),
    );
  }
}
