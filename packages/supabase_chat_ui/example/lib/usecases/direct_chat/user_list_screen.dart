import 'package:flutter/material.dart';
import 'package:supabase_chat_sdk/supabase_chat_sdk.dart';
import 'package:supabase_chat_ui/supabase_chat_ui.dart';

import 'lazy_chat_screen.dart';

/// Screen showing list of users available for direct chat.
class UserListScreen extends StatefulWidget {
  final String currentUserId;
  final VoidCallback onSignOut;

  const UserListScreen({
    super.key,
    required this.currentUserId,
    required this.onSignOut,
  });

  @override
  State<UserListScreen> createState() => _UserListScreenState();
}

class _UserListScreenState extends State<UserListScreen> {
  final _client = ChatClient.instance;
  List<Profile> _users = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadUsers();
  }

  Future<void> _loadUsers() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      // Fetch all profiles from Supabase (excluding current user)
      final response = await _client.supabase
          .from('profiles')
          .select()
          .neq('id', widget.currentUserId)
          .order('username');

      final users = (response as List)
          .map((row) => Profile.fromRow(row as Map<String, dynamic>))
          .toList();

      setState(() {
        _users = users;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  void _openDirectChat(Profile otherUser) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => LazyChatScreen(
          currentUserId: widget.currentUserId,
          otherUser: otherUser,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = ChatTheme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Direct Chat'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: widget.onSignOut,
            tooltip: 'Sign Out',
          ),
        ],
      ),
      body: _buildBody(theme),
    );
  }

  Widget _buildBody(ChatTheme theme) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 64, color: Colors.red),
            const SizedBox(height: 16),
            Text('Error: $_error'),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _loadUsers,
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    if (_users.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.people_outline, size: 64, color: Colors.grey),
            SizedBox(height: 16),
            Text('No users found'),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Info banner
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          color: theme.colors.primary.withValues(alpha: 0.1),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.info_outline, size: 20, color: theme.colors.primary),
                  const SizedBox(width: 8),
                  const Text(
                    'Lazy Channel Creation',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              const Text(
                'Select a user to start chatting. The channel will be created '
                'automatically when you send the first message.',
                style: TextStyle(fontSize: 13),
              ),
            ],
          ),
        ),

        // User list
        Expanded(
          child: ListView.builder(
            itemCount: _users.length,
            itemBuilder: (context, index) {
              final user = _users[index];
              return ListTile(
                leading: ChatUserAvatar(
                  profile: user,
                  size: 48,
                  showOnlineStatus: true,
                ),
                title: Text(
                  user.displayName,
                  style: theme.textStyles.channelTitle,
                ),
                subtitle: user.status.isOnline
                    ? Text('Online', style: TextStyle(color: theme.colors.onlineIndicator))
                    : const Text('Offline'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _openDirectChat(user),
              );
            },
          ),
        ),
      ],
    );
  }
}
