import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../../theme/chat_theme.dart';
import '../../theme/platform_adaptive.dart';

/// Image attachment widget with tap-to-view functionality.
///
/// Displays image thumbnails in messages with loading states.
/// Taps open full-screen image viewer.
class ChatImageAttachment extends StatelessWidget {
  /// Image URL to display.
  final String imageUrl;

  /// Optional width constraint.
  final double? width;

  /// Optional height constraint.
  final double? height;

  /// Border radius for image.
  final BorderRadius? borderRadius;

  /// Callback when image is tapped.
  final VoidCallback? onTap;

  /// Whether to show loading indicator.
  final bool showLoading;

  const ChatImageAttachment({
    super.key,
    required this.imageUrl,
    this.width,
    this.height,
    this.borderRadius,
    this.onTap,
    this.showLoading = true,
  });

  @override
  Widget build(BuildContext context) {
    final theme = ChatTheme.of(context);
    final effectiveRadius = borderRadius ?? theme.messageTheme.attachmentRadius;

    return GestureDetector(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: effectiveRadius,
        child: Container(
          width: width,
          height: height,
          constraints: BoxConstraints(
            maxWidth: theme.messageTheme.attachmentMaxWidth,
            maxHeight: theme.messageTheme.attachmentMaxHeight,
          ),
          child: CachedNetworkImage(
            imageUrl: imageUrl,
            fit: BoxFit.cover,
            placeholder: showLoading
                ? (context, url) => Container(
                      color: theme.messageTheme.attachmentBackgroundColor,
                      child: const Center(
                        child: AdaptiveLoadingIndicator(size: 24),
                      ),
                    )
                : null,
            errorWidget: (context, url, error) => Container(
              color: theme.messageTheme.attachmentBackgroundColor,
              child: Center(
                child: Icon(
                  Icons.broken_image_outlined,
                  size: 48,
                  color: theme.colors.textSecondary,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Multiple images in a grid layout.
class ChatImageAttachmentGrid extends StatelessWidget {
  /// List of image URLs to display.
  final List<String> imageUrls;

  /// Maximum number of images to show (rest will show "+X" overlay).
  final int maxVisible;

  /// Spacing between images.
  final double spacing;

  /// Callback when an image is tapped (passes index).
  final void Function(int index)? onImageTap;

  const ChatImageAttachmentGrid({
    super.key,
    required this.imageUrls,
    this.maxVisible = 4,
    this.spacing = 4,
    this.onImageTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = ChatTheme.of(context);
    final count = imageUrls.length;
    final visibleCount = count > maxVisible ? maxVisible : count;
    final remaining = count - maxVisible;

    if (count == 0) return const SizedBox.shrink();

    // Single image: full width
    if (count == 1) {
      return ChatImageAttachment(
        imageUrl: imageUrls[0],
        onTap: () => onImageTap?.call(0),
      );
    }

    // Two images: side by side
    if (count == 2) {
      return Row(
        children: [
          Expanded(
            child: ChatImageAttachment(
              imageUrl: imageUrls[0],
              height: 180,
              onTap: () => onImageTap?.call(0),
            ),
          ),
          SizedBox(width: spacing),
          Expanded(
            child: ChatImageAttachment(
              imageUrl: imageUrls[1],
              height: 180,
              onTap: () => onImageTap?.call(1),
            ),
          ),
        ],
      );
    }

    // Three or more: grid layout
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // First row
        Row(
          children: [
            Expanded(
              child: ChatImageAttachment(
                imageUrl: imageUrls[0],
                height: 140,
                onTap: () => onImageTap?.call(0),
              ),
            ),
            if (visibleCount > 1) ...[
              SizedBox(width: spacing),
              Expanded(
                child: ChatImageAttachment(
                  imageUrl: imageUrls[1],
                  height: 140,
                  onTap: () => onImageTap?.call(1),
                ),
              ),
            ],
          ],
        ),
        // Second row (if 3+ images)
        if (visibleCount > 2) ...[
          SizedBox(height: spacing),
          Row(
            children: [
              Expanded(
                child: ChatImageAttachment(
                  imageUrl: imageUrls[2],
                  height: 140,
                  onTap: () => onImageTap?.call(2),
                ),
              ),
              if (visibleCount > 3) ...[
                SizedBox(width: spacing),
                Expanded(
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      ChatImageAttachment(
                        imageUrl: imageUrls[3],
                        height: 140,
                        onTap: () => onImageTap?.call(3),
                      ),
                      // Overlay showing "+X more" if there are more images
                      if (remaining > 0)
                        Container(
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.6),
                            borderRadius: theme.messageTheme.attachmentRadius,
                          ),
                          child: Center(
                            child: Text(
                              '+$remaining',
                              style: theme.textStyles.messageTextOwn.copyWith(
                                fontSize: 24,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ],
      ],
    );
  }
}
