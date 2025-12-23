/// Supabase Chat UI - Pre-built UI components for Supabase Chat SDK.
///
/// This package provides beautiful, customizable chat widgets that work
/// seamlessly with [supabase_chat_sdk].
///
/// ## Getting Started
///
/// ```dart
/// import 'package:supabase_chat_sdk/supabase_chat_sdk.dart';
/// import 'package:supabase_chat_ui/supabase_chat_ui.dart';
///
/// // Use pre-built widgets
/// ChatChannelListView(
///   onChannelTap: (channel) => Navigator.push(...),
/// )
/// ```
library supabase_chat_ui;

// Theme
export 'src/theme/chat_theme.dart';
export 'src/theme/chat_colors.dart';

// Widgets
export 'src/widgets/channel_list/channel_list_view.dart';
export 'src/widgets/channel_list/channel_list_tile.dart';
export 'src/widgets/message_list/message_list_view.dart';
export 'src/widgets/message_list/message_bubble.dart';
export 'src/widgets/message_input/message_input.dart';
export 'src/widgets/user_avatar/user_avatar.dart';

// Screens
export 'src/screens/channel_list_screen.dart';
export 'src/screens/chat_screen.dart';
