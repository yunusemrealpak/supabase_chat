import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:supabase_chat_sdk/supabase_chat_sdk.dart';
import '../../theme/chat_theme.dart';

/// A circular avatar widget for displaying user profile images.
///
/// Shows online status indicator and handles loading/error states.
class ChatUserAvatar extends StatelessWidget {
  /// The user profile to display.
  final Profile? profile;

  /// URL of the avatar image.
  final String? imageUrl;

  /// Size of the avatar.
  final double? size;

  /// Whether to show online status indicator.
  final bool showOnlineStatus;

  /// Placeholder widget when no image is available.
  final Widget? placeholder;

  /// Called when the avatar is tapped.
  final VoidCallback? onTap;

  const ChatUserAvatar({
    super.key,
    this.profile,
    this.imageUrl,
    this.size,
    this.showOnlineStatus = true,
    this.placeholder,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = ChatTheme.of(context);
    final avatarSize = size ?? theme.avatarTheme.sizeMedium;
    final url = imageUrl ?? profile?.avatarUrl;
    final isOnline = profile?.isOnline ?? false;

    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: avatarSize,
        height: avatarSize,
        child: Stack(
          children: [
            // Avatar
            ClipRRect(
              borderRadius: BorderRadius.circular(avatarSize / 2),
              child: url != null
                  ? CachedNetworkImage(
                      imageUrl: url,
                      width: avatarSize,
                      height: avatarSize,
                      fit: BoxFit.cover,
                      placeholder: (context, url) => _buildPlaceholder(theme, avatarSize),
                      errorWidget: (context, url, error) => _buildPlaceholder(theme, avatarSize),
                    )
                  : _buildPlaceholder(theme, avatarSize),
            ),
            // Online indicator
            if (showOnlineStatus)
              Positioned(
                right: 0,
                bottom: 0,
                child: Container(
                  width: avatarSize * 0.3,
                  height: avatarSize * 0.3,
                  decoration: BoxDecoration(
                    color: isOnline
                        ? theme.colors.onlineIndicator
                        : theme.colors.offlineIndicator,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: theme.colors.channelBackground,
                      width: 2,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildPlaceholder(ChatTheme theme, double size) {
    if (placeholder != null) return placeholder!;

    final initial = profile?.username?.isNotEmpty == true
        ? profile!.username![0].toUpperCase()
        : '?';

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: theme.colors.primary.withValues(alpha: 0.2),
        shape: BoxShape.circle,
      ),
      child: Center(
        child: Text(
          initial,
          style: TextStyle(
            color: theme.colors.primary,
            fontSize: size * 0.4,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}
