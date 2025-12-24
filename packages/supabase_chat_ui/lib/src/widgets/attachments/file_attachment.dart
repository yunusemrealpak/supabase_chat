import 'package:flutter/material.dart';
import '../../theme/chat_theme.dart';

/// File attachment widget for documents, PDFs, etc.
///
/// Displays file name, size, and icon with download/open action.
class ChatFileAttachment extends StatelessWidget {
  /// File name with extension.
  final String fileName;

  /// File size in bytes.
  final int? fileSize;

  /// File URL for download/open.
  final String fileUrl;

  /// Callback when file is tapped.
  final VoidCallback? onTap;

  /// Custom icon based on file type (optional).
  final IconData? icon;

  /// Whether file is currently downloading.
  final bool isDownloading;

  /// Download progress (0.0 to 1.0).
  final double? downloadProgress;

  const ChatFileAttachment({
    super.key,
    required this.fileName,
    this.fileSize,
    required this.fileUrl,
    this.onTap,
    this.icon,
    this.isDownloading = false,
    this.downloadProgress,
  });

  IconData _getFileIcon() {
    if (icon != null) return icon!;

    final extension = fileName.split('.').last.toLowerCase();
    switch (extension) {
      case 'pdf':
        return Icons.picture_as_pdf;
      case 'doc':
      case 'docx':
        return Icons.description;
      case 'xls':
      case 'xlsx':
        return Icons.table_chart;
      case 'ppt':
      case 'pptx':
        return Icons.slideshow;
      case 'zip':
      case 'rar':
        return Icons.folder_zip;
      case 'txt':
        return Icons.text_snippet;
      default:
        return Icons.insert_drive_file;
    }
  }

  String _formatFileSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    if (bytes < 1024 * 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB';
  }

  @override
  Widget build(BuildContext context) {
    final theme = ChatTheme.of(context);

    return InkWell(
      onTap: isDownloading ? null : onTap,
      borderRadius: theme.messageTheme.attachmentRadius,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: theme.messageTheme.attachmentBackgroundColor,
          borderRadius: theme.messageTheme.attachmentRadius,
          border: Border.all(
            color: theme.colors.border,
            width: 1,
          ),
        ),
        child: Row(
          children: [
            // File icon
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: theme.colors.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                _getFileIcon(),
                color: theme.colors.primary,
                size: 24,
              ),
            ),
            const SizedBox(width: 12),

            // File info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    fileName,
                    style: theme.textStyles.messageText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  if (isDownloading && downloadProgress != null)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Downloading ${(downloadProgress! * 100).toInt()}%',
                          style: theme.textStyles.messageTimestamp,
                        ),
                        const SizedBox(height: 4),
                        LinearProgressIndicator(
                          value: downloadProgress,
                          backgroundColor: theme.colors.border,
                          valueColor: AlwaysStoppedAnimation(theme.colors.primary),
                        ),
                      ],
                    )
                  else if (fileSize != null)
                    Text(
                      _formatFileSize(fileSize!),
                      style: theme.textStyles.messageTimestamp,
                    ),
                ],
              ),
            ),

            // Download/Open icon
            if (!isDownloading)
              Icon(
                Icons.download,
                color: theme.colors.primary,
                size: 20,
              ),
          ],
        ),
      ),
    );
  }
}
