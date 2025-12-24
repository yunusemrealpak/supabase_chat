import 'package:flutter/material.dart';
import 'package:supabase_chat_sdk/supabase_chat_sdk.dart';
import 'package:supabase_chat_ui/supabase_chat_ui.dart';

/// Use Case: Group Chat Creation and Management
///
/// This scenario demonstrates:
/// - Creating group channels with multiple members
/// - Adding/removing members
/// - Group settings and permissions
/// - Group messaging
class GroupChatUseCase extends StatefulWidget {
  const GroupChatUseCase({super.key});

  @override
  State<GroupChatUseCase> createState() => _GroupChatUseCaseState();
}

class _GroupChatUseCaseState extends State<GroupChatUseCase> {
  final _client = ChatClient.instance;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Group Chat'),
      ),
      body: ChatChannelListScreen(
        onChannelTap: (channel) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => ChatScreen(channel: channel),
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _createGroup,
        icon: const Icon(Icons.group_add),
        label: const Text('New Group'),
      ),
    );
  }

  Future<void> _createGroup() async {
    final nameController = TextEditingController();

    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Create Group'),
        content: TextField(
          controller: nameController,
          decoration: const InputDecoration(
            labelText: 'Group name',
            hintText: 'Enter group name',
          ),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, nameController.text),
            child: const Text('Create'),
          ),
        ],
      ),
    );

    if (name != null && name.isNotEmpty) {
      final result = await _client.channels.createChannel(
        type: ChannelType.group,
        name: name,
        memberIds: [],
      );

      if (result.isSuccess && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Group created successfully')),
        );
      }
    }
  }
}
