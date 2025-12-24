import 'package:flutter/material.dart';
import 'package:supabase_chat_ui/supabase_chat_ui.dart';

/// Comprehensive showcase of all chat UI components.
class ComponentShowcase extends StatefulWidget {
  const ComponentShowcase({super.key});

  @override
  State<ComponentShowcase> createState() => _ComponentShowcaseState();
}

class _ComponentShowcaseState extends State<ComponentShowcase> {
  int _selectedIndex = 0;

  final List<ShowcaseCategory> _categories = [
    ShowcaseCategory('Theme', ThemeShowcase()),
    ShowcaseCategory('Widgets', WidgetsShowcase()),
    ShowcaseCategory('Badges', BadgesShowcase()),
    ShowcaseCategory('Attachments', AttachmentsShowcase()),
    ShowcaseCategory('Reactions', ReactionsShowcase()),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Component Showcase'),
      ),
      body: Row(
        children: [
          NavigationRail(
            selectedIndex: _selectedIndex,
            onDestinationSelected: (index) {
              setState(() => _selectedIndex = index);
            },
            labelType: NavigationRailLabelType.all,
            destinations: _categories
                .map((cat) => NavigationRailDestination(
                      icon: const Icon(Icons.widgets),
                      label: Text(cat.name),
                    ))
                .toList(),
          ),
          const VerticalDivider(thickness: 1, width: 1),
          Expanded(child: _categories[_selectedIndex].widget),
        ],
      ),
    );
  }
}

class ShowcaseCategory {
  final String name;
  final Widget widget;
  ShowcaseCategory(this.name, this.widget);
}

class ThemeShowcase extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = ChatTheme.of(context);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _Section('Colors', [
          _ColorSwatch('Primary', theme.colors.primary),
          _ColorSwatch('Secondary', theme.colors.secondary),
          _ColorSwatch('Background', theme.colors.background),
          _ColorSwatch('Surface', theme.colors.surface),
          _ColorSwatch('Error', theme.colors.error),
        ]),
        _Section('Text Styles', [
          Text('Channel Title', style: theme.textStyles.channelTitle),
          Text('Message Text', style: theme.textStyles.messageText),
          Text('Timestamp', style: theme.textStyles.messageTimestamp),
          Text('Typing Text', style: theme.textStyles.typingText),
        ]),
      ],
    );
  }
}

class WidgetsShowcase extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _Section('Typing Indicator', [
          ChatTypingIndicator(typingUsers: ['Alice', 'Bob']),
          const SizedBox(height: 8),
          ChatTypingIndicator(typingUsers: ['Charlie'], showUserNames: false),
        ]),
        _Section('Date Separator', [
          ChatDateSeparator(date: DateTime.now()),
        ]),
        _Section('Loading Indicator', [
          ChatLoadingIndicator(message: 'Loading messages...'),
        ]),
      ],
    );
  }
}

class BadgesShowcase extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _Section('Unread Badge', [
          Row(
            children: [
              ChatUnreadBadge(count: 5),
              const SizedBox(width: 16),
              ChatUnreadBadge(count: 42),
              const SizedBox(width: 16),
              ChatUnreadBadge(count: 150),
            ],
          ),
        ]),
        _Section('Online Indicator', [
          Row(
            children: [
              ChatOnlineIndicator(isOnline: true),
              const SizedBox(width: 16),
              ChatOnlineIndicator(isOnline: false),
            ],
          ),
        ]),
      ],
    );
  }
}

class AttachmentsShowcase extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _Section('Image Attachment', [
          ChatImageAttachment(
            imageUrl: 'https://via.placeholder.com/300',
            width: 200,
            height: 200,
          ),
        ]),
        _Section('File Attachment', [
          ChatFileAttachment(
            fileName: 'document.pdf',
            fileSize: 1024 * 500,
            fileUrl: 'https://example.com/file.pdf',
          ),
        ]),
        _Section('Voice Message Player', [
          ChatVoiceMessagePlayer(
            audioUrl: 'https://example.com/audio.mp3',
            duration: Duration(seconds: 45),
            isOwnMessage: false,
          ),
        ]),
      ],
    );
  }
}

class ReactionsShowcase extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _Section('Reactions List', [
          ChatReactionsList(
            reactions: {'👍': 5, '❤️': 3, '😂': 8, '🔥': 2},
            userReactions: {'👍', '😂'},
          ),
        ]),
        _Section('Reaction Picker Button', [
          ElevatedButton(
            onPressed: () {
              ChatReactionPicker.show(context: context);
            },
            child: const Text('Open Reaction Picker'),
          ),
        ]),
      ],
    );
  }
}

// Helper Widgets
class _Section extends StatelessWidget {
  final String title;
  final List<Widget> children;

  const _Section(this.title, this.children);

  @override
  Widget build(BuildContext context) {
    final theme = ChatTheme.of(context);

    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title.toUpperCase(), style: theme.textStyles.sectionHeader),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }
}

class _ColorSwatch extends StatelessWidget {
  final String name;
  final Color color;

  const _ColorSwatch(this.name, this.color);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.grey.shade300),
            ),
          ),
          const SizedBox(width: 12),
          Text(name),
        ],
      ),
    );
  }
}
