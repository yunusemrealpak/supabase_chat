import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../theme/chat_theme.dart';

/// Date separator widget for message lists.
///
/// Displays a date label between message groups (e.g., "Today", "Yesterday", "Dec 23, 2024").
class ChatDateSeparator extends StatelessWidget {
  /// The date to display.
  final DateTime date;

  /// Custom date format (optional).
  final DateFormat? dateFormat;

  const ChatDateSeparator({
    super.key,
    required this.date,
    this.dateFormat,
  });

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final targetDate = DateTime(date.year, date.month, date.day);

    if (targetDate == today) {
      return 'Today';
    } else if (targetDate == yesterday) {
      return 'Yesterday';
    } else if (now.difference(targetDate).inDays < 7) {
      // Within a week: show day name
      return DateFormat('EEEE').format(date);
    } else if (now.year == date.year) {
      // Same year: show month and day
      return DateFormat('MMMM d').format(date);
    } else {
      // Different year: show full date
      return DateFormat('MMMM d, yyyy').format(date);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = ChatTheme.of(context);
    final dateText = dateFormat != null ? dateFormat!.format(date) : _formatDate(date);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Row(
        children: [
          Expanded(
            child: Divider(
              color: theme.colors.border,
              thickness: 0.5,
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: theme.colors.background.withValues(alpha: 0.9),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: theme.colors.border,
                  width: 0.5,
                ),
              ),
              child: Text(
                dateText,
                style: theme.textStyles.dateSeparator,
              ),
            ),
          ),
          Expanded(
            child: Divider(
              color: theme.colors.border,
              thickness: 0.5,
            ),
          ),
        ],
      ),
    );
  }
}
