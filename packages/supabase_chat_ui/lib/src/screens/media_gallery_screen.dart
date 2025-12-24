import 'package:flutter/material.dart';
import '../theme/chat_theme.dart';
import '../widgets/attachments/image_attachment.dart';
import '../widgets/attachments/image_viewer.dart';

class ChatMediaGalleryScreen extends StatelessWidget {
  final List<String> imageUrls;
  final List<String> videoUrls;
  final List<String> fileUrls;

  const ChatMediaGalleryScreen({
    super.key,
    this.imageUrls = const [],
    this.videoUrls = const [],
    this.fileUrls = const [],
  });

  @override
  Widget build(BuildContext context) {
    final theme = ChatTheme.of(context);

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Shared Media'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Photos', icon: Icon(Icons.photo)),
              Tab(text: 'Videos', icon: Icon(Icons.videocam)),
              Tab(text: 'Files', icon: Icon(Icons.insert_drive_file)),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _buildPhotosTab(context, theme),
            _buildVideosTab(context, theme),
            _buildFilesTab(context, theme),
          ],
        ),
      ),
    );
  }

  Widget _buildPhotosTab(BuildContext context, ChatTheme theme) {
    if (imageUrls.isEmpty) {
      return _buildEmptyState('No photos shared yet', Icons.photo);
    }

    return GridView.builder(
      padding: const EdgeInsets.all(4),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 4,
        mainAxisSpacing: 4,
      ),
      itemCount: imageUrls.length,
      itemBuilder: (context, index) {
        return ChatImageAttachment(
          imageUrl: imageUrls[index],
          onTap: () => ChatImageViewer.show(
            context: context,
            imageUrls: imageUrls,
            initialIndex: index,
          ),
        );
      },
    );
  }

  Widget _buildVideosTab(BuildContext context, ChatTheme theme) {
    if (videoUrls.isEmpty) {
      return _buildEmptyState('No videos shared yet', Icons.videocam);
    }

    return GridView.builder(
      padding: const EdgeInsets.all(4),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 4,
        mainAxisSpacing: 4,
      ),
      itemCount: videoUrls.length,
      itemBuilder: (context, index) {
        return Stack(
          fit: StackFit.expand,
          children: [
            ChatImageAttachment(imageUrl: videoUrls[index]),
            Container(
              color: Colors.black.withValues(alpha: 0.3),
              child: const Icon(Icons.play_circle_outline, size: 48, color: Colors.white),
            ),
          ],
        );
      },
    );
  }

  Widget _buildFilesTab(BuildContext context, ChatTheme theme) {
    if (fileUrls.isEmpty) {
      return _buildEmptyState('No files shared yet', Icons.insert_drive_file);
    }

    return ListView.separated(
      itemCount: fileUrls.length,
      separatorBuilder: (context, index) => const Divider(height: 1),
      itemBuilder: (context, index) {
        return ListTile(
          leading: const Icon(Icons.insert_drive_file),
          title: Text('File ${index + 1}'),
          trailing: const Icon(Icons.download),
          onTap: () {},
        );
      },
    );
  }

  Widget _buildEmptyState(String message, IconData icon) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 64, color: Colors.grey),
          const SizedBox(height: 16),
          Text(message, style: const TextStyle(color: Colors.grey)),
        ],
      ),
    );
  }
}
