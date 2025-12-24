import 'package:flutter/material.dart';
import 'package:supabase_chat_sdk/supabase_chat_sdk.dart';

import 'user_list_screen.dart';

/// Use Case: Direct Chat with Lazy Channel Creation
///
/// This scenario demonstrates:
/// - Listing available users to chat with
/// - Lazy channel creation (channel created only when first message is sent)
/// - Direct 1-on-1 chat functionality
/// - Real-time messaging
///
/// Flow:
/// 1. User sees list of available users
/// 2. User selects another user to chat with
/// 3. If no channel exists yet, UI shows empty chat
/// 4. When first message is sent, channel is created automatically
/// 5. Subsequent messages go to the same channel
class DirectChatUseCase extends StatefulWidget {
  const DirectChatUseCase({super.key});

  @override
  State<DirectChatUseCase> createState() => _DirectChatUseCaseState();
}

class _DirectChatUseCaseState extends State<DirectChatUseCase> {
  final _client = ChatClient.instance;
  bool _isConnected = false;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _checkConnection();
  }

  Future<void> _checkConnection() async {
    setState(() => _isLoading = true);

    try {
      // Check if user is already signed in
      if (_client.supabase.auth.currentUser != null) {
        await _client.connectUser();
        setState(() {
          _isConnected = true;
          _isLoading = false;
        });
        return;
      }

      // Auto sign-in for demo (User 1)
      await _signIn();
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Connection error: $e')),
        );
      }
    }
  }

  Future<void> _signIn() async {
    try {
      // Sign in as User 1: 02f9f2f5-9b96-4115-965f-874c06e09588
      await _client.supabase.auth.signInWithPassword(
        email: 'byusneus@gmail.com',
        password: '12345678Ye*',
      );

      // Connect user and start PowerSync
      await _client.connectUser();

      // Give PowerSync a moment to start syncing
      // This ensures profiles are available when UserListScreen loads
      await Future.delayed(const Duration(milliseconds: 500));

      setState(() {
        _isConnected = true;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      rethrow;
    }
  }

  Future<void> _signOut() async {
    try {
      await _client.supabase.auth.signOut();
      setState(() => _isConnected = false);
      if (mounted) {
        Navigator.of(context).popUntil((route) => route.isFirst);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Sign out failed: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(title: const Text('Direct Chat')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (!_isConnected) {
      return Scaffold(
        appBar: AppBar(title: const Text('Direct Chat')),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.person_off, size: 64, color: Colors.grey),
              const SizedBox(height: 16),
              const Text('Not connected'),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: _checkConnection,
                child: const Text('Connect'),
              ),
            ],
          ),
        ),
      );
    }

    return UserListScreen(
      currentUserId: _client.supabase.auth.currentUser!.id,
      onSignOut: _signOut,
    );
  }
}
