/// Supabase Chat SDK - Offline-first chat functionality built on Supabase and PowerSync.
library supabase_chat_sdk;

// Re-export commonly used Supabase types
export 'package:supabase_flutter/supabase_flutter.dart'
    show AuthChangeEvent, AuthState, User, Session;

// Core
export 'src/client.dart';
export 'src/connector.dart' show RetryConfig, OperationErrorCallback, OperationSuccessCallback;

// Core utilities
export 'src/core/exceptions.dart';
export 'src/core/result.dart';
export 'src/core/connection_state.dart';

// Models
export 'src/models/channel.dart';
export 'src/models/channel_member.dart';
export 'src/models/custom_event.dart';
export 'src/models/message.dart';
export 'src/models/message_read.dart';
export 'src/models/profile.dart';
export 'src/models/reaction.dart';
export 'src/models/user_block.dart';

// Repositories (for advanced usage)
export 'src/repositories/channel_repository.dart';
export 'src/repositories/message_repository.dart';
export 'src/repositories/profile_repository.dart';
export 'src/repositories/read_receipt_repository.dart';
export 'src/repositories/reaction_repository.dart';
export 'src/repositories/user_block_repository.dart';

// Services
export 'src/services/custom_event_service.dart';
export 'src/services/file_upload_service.dart';
export 'src/services/push_notification_service.dart';
export 'src/services/realtime_service.dart';
