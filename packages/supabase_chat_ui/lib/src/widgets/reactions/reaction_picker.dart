import 'package:flutter/material.dart';
import '../../theme/chat_theme.dart';
import '../../theme/platform_adaptive.dart';

/// Emoji reaction picker shown as bottom sheet.
///
/// Allows users to select emoji reactions for messages.
class ChatReactionPicker extends StatelessWidget {
  /// Callback when a reaction is selected.
  final void Function(String emoji) onReactionSelected;

  /// List of available reactions.
  /// Defaults to common emoji reactions.
  final List<String> reactions;

  const ChatReactionPicker({
    super.key,
    required this.onReactionSelected,
    List<String>? reactions,
  }) : reactions = reactions ?? _defaultReactions;

  static const List<String> _defaultReactions = [
    '👍', '❤️', '😂', '😮', '😢', '😡',
    '🎉', '🔥', '👏', '💯', '🙏', '💪',
  ];

  /// Show reaction picker as bottom sheet.
  static Future<String?> show({
    required BuildContext context,
    List<String>? reactions,
  }) {
    return AdaptiveBottomSheet.show<String>(
      context: context,
      builder: (context) => ChatReactionPicker(
        reactions: reactions,
        onReactionSelected: (emoji) => Navigator.pop(context, emoji),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = ChatTheme.of(context);

    return Container(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 16,
        bottom: MediaQuery.of(context).padding.bottom + 16,
      ),
      decoration: BoxDecoration(
        color: theme.colors.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              Text(
                'React to message',
                style: theme.textStyles.sectionHeader,
              ),
              const Spacer(),
              IconButton(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close),
                iconSize: 20,
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Reaction grid
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 6,
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
            ),
            itemCount: reactions.length,
            itemBuilder: (context, index) {
              final emoji = reactions[index];
              return _ReactionButton(
                emoji: emoji,
                onTap: () => onReactionSelected(emoji),
                theme: theme,
              );
            },
          ),
        ],
      ),
    );
  }
}

/// Individual reaction button in the picker.
class _ReactionButton extends StatelessWidget {
  final String emoji;
  final VoidCallback onTap;
  final ChatTheme theme;

  const _ReactionButton({
    required this.emoji,
    required this.onTap,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        decoration: BoxDecoration(
          color: theme.colors.background,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: theme.colors.border,
            width: 1,
          ),
        ),
        child: Center(
          child: Text(
            emoji,
            style: const TextStyle(fontSize: 28),
          ),
        ),
      ),
    );
  }
}
