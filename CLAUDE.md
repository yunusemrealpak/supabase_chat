# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

This is **Supabase Chat** - a Flutter chat SDK monorepo built on Supabase and PowerSync. It provides offline-first real-time chat functionality with automatic sync.

### Packages

- **supabase_chat_sdk**: Core SDK with data models, repositories, and PowerSync integration
- **supabase_chat_ui**: Pre-built UI components and screens for rapid development

## Commands

```bash
# Install melos globally (one-time setup)
dart pub global activate melos

# Bootstrap all packages (install dependencies)
melos bootstrap

# Run static analysis in all packages
melos analyze

# Run tests in all packages
melos test

# Format code in all packages
melos format

# Clean all packages
melos clean

# Run example app
melos run:example

# Or directly
cd example && flutter run
```

## Architecture

### Core Components (supabase_chat_sdk)

- **ChatClient** (`packages/supabase_chat_sdk/lib/src/client.dart`): Singleton entry point for SDK. Handles initialization of Supabase and PowerSync, manages user connection/disconnection.

- **SupabaseChatConnector** (`packages/supabase_chat_sdk/lib/src/connector.dart`): PowerSync backend connector that handles authentication credentials and data upload (CRUD operations) to Supabase.

- **Schema** (`packages/supabase_chat_sdk/lib/src/schema.dart`): PowerSync schema definition with tables for messages, profiles, channels, reactions, read receipts, etc.

### UI Components (supabase_chat_ui)

- **ChatTheme**: Theming system with light/dark presets
- **ChatChannelListView**: Scrollable channel list widget
- **ChatMessageListView**: Scrollable message list widget
- **ChatMessageBubble**: Individual message bubble
- **ChatMessageInput**: Text input with attachments
- **ChatUserAvatar**: User avatar with online status

### Data Flow

1. SDK initializes Supabase and local PowerSync SQLite database
2. User connects via `ChatClient.connectUser()` which starts sync
3. Local writes go to PowerSync DB, then sync to Supabase via connector
4. Remote changes sync down automatically via PowerSync

### Key Dependencies

- `supabase_flutter`: Supabase client for auth and backend
- `powersync`: Offline-first sync engine with local SQLite
- `cached_network_image`: Image caching for avatars and media

## Package Structure

```
supabase_chat/
├── melos.yaml                    # Melos workspace config
├── pubspec.yaml                  # Workspace dependencies
├── packages/
│   ├── supabase_chat_sdk/        # Core SDK package
│   │   ├── lib/
│   │   │   ├── supabase_chat_sdk.dart
│   │   │   └── src/
│   │   │       ├── client.dart
│   │   │       ├── connector.dart
│   │   │       ├── schema.dart
│   │   │       ├── models/
│   │   │       └── repositories/
│   │   └── pubspec.yaml
│   └── supabase_chat_ui/         # UI components package
│       ├── lib/
│       │   ├── supabase_chat_ui.dart
│       │   └── src/
│       │       ├── theme/
│       │       ├── widgets/
│       │       └── screens/
│       └── pubspec.yaml
├── example/                      # Example Flutter app
└── supabase/                     # Supabase config & migrations
    ├── migrations/
    └── sync_rules.yaml
```
