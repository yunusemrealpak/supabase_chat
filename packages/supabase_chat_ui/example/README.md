# Supabase Chat UI - Example App

This example app showcases different use cases and implementation patterns for the `supabase_chat_ui` package.

## 📁 Project Structure

```
example/lib/
├── main.dart                          # App entry point & scenario selector
├── scenario_selector.dart             # Scenario selection UI
└── usecases/                          # Use case implementations
    ├── direct_chat/                   # Direct messaging (lazy creation)
    │   ├── direct_chat_usecase.dart
    │   ├── user_list_screen.dart
    │   └── lazy_chat_screen.dart
    ├── group_chat/                    # Group conversations
    │   └── group_chat_usecase.dart
    └── component_showcase/            # UI components demo
        └── component_showcase.dart
```

## 🎯 Available Scenarios

### 1. Direct Chat (Lazy Creation) ⭐
**Path:** `usecases/direct_chat/`

Demonstrates one-on-one messaging with lazy channel creation pattern.

**Features:**
- User listing
- Automatic channel detection
- Lazy channel creation (created only when first message is sent)
- Real-time messaging

**Flow:**
1. Select a user from the list
2. Check if a channel already exists between the two users
3. If no channel exists, show empty chat UI
4. When first message is sent, create the channel automatically
5. Subsequent messages use the created channel

**Key Files:**
- `direct_chat_usecase.dart` - Main use case entry point
- `user_list_screen.dart` - List of users to chat with
- `lazy_chat_screen.dart` - Chat UI with lazy channel creation logic

## 🚀 Running the Example

1. **Select a scenario** from the home screen to explore different use cases.

## 💡 Use Case Implementation Guide

### Adding a New Use Case

1. Create a new folder in `usecases/`
2. Register the scenario in `main.dart`
3. Implement your use case widget

## 📖 Related Documentation

- [supabase_chat_sdk](../../supabase_chat_sdk/README.md) - Core SDK documentation
- [supabase_chat_ui](../README.md) - UI package documentation
