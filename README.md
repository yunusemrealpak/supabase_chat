# Supabase Chat

A professional Flutter chat SDK built on Supabase and PowerSync, providing offline-first real-time chat functionality with automatic sync.

[![pub package](https://img.shields.io/pub/v/supabase_chat_sdk.svg)](https://pub.dev/packages/supabase_chat_sdk)
[![pub package](https://img.shields.io/pub/v/supabase_chat_ui.svg)](https://pub.dev/packages/supabase_chat_ui)

## 📦 Packages

This monorepo contains two packages:

| Package | Description | Version |
|---------|-------------|---------|
| [supabase_chat_sdk](./packages/supabase_chat_sdk) | Core SDK with offline-first data layer | [![pub](https://img.shields.io/pub/v/supabase_chat_sdk.svg)](https://pub.dev/packages/supabase_chat_sdk) |
| [supabase_chat_ui](./packages/supabase_chat_ui) | Pre-built UI components and screens | [![pub](https://img.shields.io/pub/v/supabase_chat_ui.svg)](https://pub.dev/packages/supabase_chat_ui) |

## ✨ Features

- **Offline-First**: Powered by PowerSync for seamless offline support
- **Real-time**: Live updates using Supabase Realtime
- **Type-Safe**: Full TypeScript-style type safety with Dart
- **Customizable**: Flexible theming and component customization
- **Production-Ready**: Error handling, retry logic, and state management
- **Feature-Rich**:
  - Direct, Group, and Public channels
  - Message read receipts
  - Emoji reactions
  - File uploads (images, videos, files)
  - Typing indicators
  - User presence (online/offline)
  - Push notifications
  - User blocking
  - Message search
  - Pagination

## 🚀 Quick Start

### 1. Add Dependencies

```yaml
dependencies:
  supabase_chat_sdk: ^0.1.0
  supabase_chat_ui: ^0.1.0  # Optional, for pre-built UI
```

### 2. Initialize SDK

```dart
await ChatClient.instance.initialize(
  supabaseUrl: 'YOUR_SUPABASE_URL',
  supabaseAnonKey: 'YOUR_SUPABASE_ANON_KEY',
  powerSyncUrl: 'YOUR_POWERSYNC_URL',
);
```

### 3. Connect User

```dart
// After Supabase auth sign-in
await ChatClient.instance.connectUser();
```

### 4. Use Pre-built UI

```dart
// Wrap your app with ChatThemeProvider
ChatThemeProvider(
  theme: ChatTheme.light(),
  child: MaterialApp(
    home: ChatChannelListScreen(
      onChannelTap: (channel) => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ChatScreen(channel: channel),
        ),
      ),
    ),
  ),
)
```

## 📖 Documentation

- [SDK Documentation](./packages/supabase_chat_sdk/README.md)
- [UI Documentation](./packages/supabase_chat_ui/README.md)
- [Example App](./example)

## 🏗️ Backend Setup

### 1. Run Supabase Migrations

```bash
cd supabase
supabase db push
```

### 2. Configure PowerSync

Upload `supabase/sync_rules.yaml` to your PowerSync instance.

### 3. Setup Storage Buckets

Create a `chat-files` storage bucket in Supabase for file uploads.

## 🎨 Customization

The UI kit supports full theming:

```dart
ChatThemeProvider(
  theme: ChatTheme(
    colors: ChatColors(
      primary: Colors.blue,
      sentMessageBackground: Colors.blue,
      receivedMessageBackground: Colors.grey.shade200,
    ),
    messageTextStyle: TextStyle(fontSize: 16),
  ),
  child: YourApp(),
)
```

## 🤝 Contributing

Contributions are welcome! Please see [CONTRIBUTING.md](./CONTRIBUTING.md) for details.

## 📄 License

This project is licensed under the MIT License - see the [LICENSE](./LICENSE) file for details.

## 🙏 Acknowledgments

- Built with [Supabase](https://supabase.com)
- Powered by [PowerSync](https://www.powersync.com)
- Inspired by [Stream Chat](https://getstream.io/chat/)

## 📧 Contact

- GitHub: [@yunusemrealpak](https://github.com/yunusemrealpak)
- Email: yunusemrealpak@gmail.com
