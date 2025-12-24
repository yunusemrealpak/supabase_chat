/// Supabase Chat SDK - UI Package Example
///
/// This example app showcases different use cases and scenarios
/// for the supabase_chat_ui package.
///
/// Select a scenario to see how to implement common chat features
/// like direct messaging, group chats, lazy channel creation, etc.
library;

import 'package:flutter/material.dart';
import 'package:supabase_chat_sdk/supabase_chat_sdk.dart';
import 'package:supabase_chat_ui/supabase_chat_ui.dart';

import 'scenario_selector.dart';
import 'usecases/component_showcase/component_showcase.dart';
import 'usecases/direct_chat/direct_chat_usecase.dart';
import 'usecases/group_chat/group_chat_usecase.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize the Chat SDK
  await ChatClient.instance.initialize(
    supabaseUrl: 'https://dfbgptppnujzhjcedsul.supabase.co',
    supabaseAnonKey:
        'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImRmYmdwdHBwbnVqemhqY2Vkc3VsIiwicm9sZSI6ImFub24iLCJpYXQiOjE3MzQ5NTgzNTgsImV4cCI6MjA1MDUzNDM1OH0.l2BkgmUQtdQ3jCEBX4rS35vPM0TvBRH6XXF-n9-RKos',
    powerSyncUrl: 'https://6947e1724011d6592459cc9f.powersync.journeyapps.com',
  );

  runApp(const ChatUIExampleApp());
}

class ChatUIExampleApp extends StatefulWidget {
  const ChatUIExampleApp({super.key});

  @override
  State<ChatUIExampleApp> createState() => _ChatUIExampleAppState();
}

class _ChatUIExampleAppState extends State<ChatUIExampleApp> {
  bool _isDark = false;

  void _toggleTheme() {
    setState(() => _isDark = !_isDark);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Chat UI Showcase',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF6366F1),
          brightness: _isDark ? Brightness.dark : Brightness.light,
        ),
        useMaterial3: true,
      ),
      // Wrap app with ChatThemeProvider
      builder: (context, child) {
        return ChatThemeProvider(
          theme: _isDark ? ChatTheme.dark() : ChatTheme.light(),
          child: child!,
        );
      },
      home: ScenarioSelectorScreen(
        scenarios: _getScenarios(),
        onToggleTheme: _toggleTheme,
      ),
    );
  }

  List<Scenario> _getScenarios() {
    return [
      // Direct Chat with Lazy Channel Creation
      Scenario(
        id: 'direct_chat',
        title: 'Direct Chat (Lazy Creation)',
        description:
            'One-on-one messaging with automatic channel creation on first message',
        icon: Icons.chat,
        color: const Color(0xFF6366F1),
        builder: () => const DirectChatUseCase(),
      ),

      // Group Chat
      Scenario(
        id: 'group_chat',
        title: 'Group Chat',
        description:
            'Create and manage group conversations with multiple members',
        icon: Icons.group,
        color: const Color(0xFF8B5CF6),
        builder: () => const GroupChatUseCase(),
      ),

      // Component Showcase
      Scenario(
        id: 'components',
        title: 'UI Components',
        description: 'Explore all available chat UI components and widgets',
        icon: Icons.widgets,
        color: const Color(0xFF10B981),
        builder: () => const ComponentShowcase(),
      ),

      // Channel List (Basic)
      Scenario(
        id: 'channel_list',
        title: 'Channel List',
        description: 'Browse all your conversations in one place',
        icon: Icons.list,
        color: const Color(0xFFF59E0B),
        builder: () => const _ChannelListUseCase(),
      ),

      // Message Features
      Scenario(
        id: 'message_features',
        title: 'Message Features',
        description: 'Reply, edit, delete, reactions, and more',
        icon: Icons.message,
        color: const Color(0xFFEC4899),
        builder: () => const _MessageFeaturesUseCase(),
      ),

      // Media & Attachments
      Scenario(
        id: 'media',
        title: 'Media & Attachments',
        description: 'Send and view images, videos, files, and voice messages',
        icon: Icons.attach_file,
        color: const Color(0xFF06B6D4),
        builder: () => const _MediaAttachmentsUseCase(),
      ),
    ];
  }
}

// Placeholder use cases (to be implemented)

class _ChannelListUseCase extends StatelessWidget {
  const _ChannelListUseCase();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Channel List')),
      body: const ChatChannelListScreen(),
      floatingActionButton: FloatingActionButton(
        onPressed: () {},
        child: const Icon(Icons.add),
      ),
    );
  }
}

class _MessageFeaturesUseCase extends StatelessWidget {
  const _MessageFeaturesUseCase();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Message Features')),
      body: const Center(
        child: Text('Coming soon: Reply, Edit, Delete, Reactions'),
      ),
    );
  }
}

class _MediaAttachmentsUseCase extends StatelessWidget {
  const _MediaAttachmentsUseCase();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Media & Attachments')),
      body: const Center(
        child: Text('Coming soon: Images, Videos, Files, Voice'),
      ),
    );
  }
}
