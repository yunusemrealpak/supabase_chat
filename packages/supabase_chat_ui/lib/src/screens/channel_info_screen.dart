import 'package:flutter/material.dart';
import 'package:supabase_chat_sdk/supabase_chat_sdk.dart';
import '../theme/chat_theme.dart';
import '../theme/platform_adaptive.dart';
import '../widgets/user_avatar/user_avatar.dart';

class ChatChannelInfoScreen extends StatelessWidget {
  final Channel channel;
  final List<Profile> members;
  final VoidCallback? onViewMedia;
  final VoidCallback? onLeaveChannel;
  final VoidCallback? onMuteToggle;
  final bool isMuted;

  const ChatChannelInfoScreen({
    super.key,
    required this.channel,
    this.members = const [],
    this.onViewMedia,
    this.onLeaveChannel,
    this.onMuteToggle,
    this.isMuted = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = ChatTheme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Channel Info'),
        elevation: 0,
      ),
      body: ListView(
        children: [
          _buildHeader(context, theme),
          const Divider(height: 1),
          _buildSection(
            theme,
            'Members (${members.length})',
            Column(
              children: members.map((member) => _buildMemberTile(member, theme)).toList(),
            ),
          ),
          const Divider(height: 1),
          _buildSection(
            theme,
            'Actions',
            Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.photo_library),
                  title: const Text('View media'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: onViewMedia,
                ),
                ListTile(
                  leading: Icon(isMuted ? Icons.volume_off : Icons.volume_up),
                  title: Text(isMuted ? 'Unmute' : 'Mute notifications'),
                  onTap: onMuteToggle,
                ),
                ListTile(
                  leading: Icon(Icons.exit_to_app, color: theme.colors.error),
                  title: Text('Leave channel', style: TextStyle(color: theme.colors.error)),
                  onTap: () => _showLeaveConfirmation(context, theme),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context, ChatTheme theme) {
    return Container(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: theme.colors.primary.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.group,
              size: 40,
              color: theme.colors.primary,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            channel.displayName ?? 'Unnamed Channel',
            style: theme.textStyles.channelInfoTitle,
            textAlign: TextAlign.center,
          ),
          if (channel.metadata.description != null && channel.metadata.description!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              channel.metadata.description!,
              style: theme.textStyles.channelInfoSubtitle,
              textAlign: TextAlign.center,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSection(ChatTheme theme, String title, Widget content) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Text(title.toUpperCase(), style: theme.textStyles.sectionHeader),
        ),
        content,
      ],
    );
  }

  Widget _buildMemberTile(Profile member, ChatTheme theme) {
    return ListTile(
      leading: ChatUserAvatar(profile: member, size: 40),
      title: Text(member.displayName),
      subtitle: member.metadata['role'] != null
          ? Text(member.metadata['role'] as String)
          : null,
    );
  }

  void _showLeaveConfirmation(BuildContext context, ChatTheme theme) {
    AdaptiveAlertDialog.show(
      context: context,
      title: 'Leave Channel',
      content: 'Are you sure you want to leave this channel?',
      cancelText: 'Cancel',
      confirmText: 'Leave',
      isDestructive: true,
    ).then((confirmed) {
      if (confirmed == true) {
        onLeaveChannel?.call();
        Navigator.pop(context);
      }
    });
  }
}
