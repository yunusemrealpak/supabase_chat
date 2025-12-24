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
export 'src/theme/chat_text_styles.dart';
export 'src/theme/chat_message_theme.dart';
export 'src/theme/chat_avatar_theme.dart';
export 'src/theme/platform_adaptive.dart';

// Widgets - Lists
export 'src/widgets/channel_list/channel_list_view.dart';
export 'src/widgets/channel_list/channel_list_tile.dart';
export 'src/widgets/channel_list/channel_list_tile_enhanced.dart';
export 'src/widgets/message_list/message_list_view.dart';
export 'src/widgets/message_list/message_bubble.dart';
export 'src/widgets/message_list/message_bubble_enhanced.dart';

// Widgets - Input
export 'src/widgets/message_input/message_input.dart';
export 'src/widgets/message_input/message_input_enhanced.dart';

// Widgets - Common
export 'src/widgets/user_avatar/user_avatar.dart';
export 'src/widgets/typing_indicator/typing_indicator.dart';
export 'src/widgets/date_separator/date_separator.dart';
export 'src/widgets/common/loading_indicator.dart';

// Widgets - Badges
export 'src/widgets/badges/unread_badge.dart';
export 'src/widgets/badges/online_indicator.dart';

// Widgets - Attachments
export 'src/widgets/attachments/image_attachment.dart';
export 'src/widgets/attachments/image_viewer.dart';
export 'src/widgets/attachments/file_attachment.dart';
export 'src/widgets/attachments/voice_message_player.dart';
export 'src/widgets/attachments/voice_message_recorder.dart';

// Widgets - Reactions
export 'src/widgets/reactions/reaction_picker.dart';
export 'src/widgets/reactions/reactions_list.dart';

// Screens
export 'src/screens/channel_list_screen.dart';
export 'src/screens/chat_screen.dart';
export 'src/screens/channel_info_screen.dart';
export 'src/screens/media_gallery_screen.dart';
