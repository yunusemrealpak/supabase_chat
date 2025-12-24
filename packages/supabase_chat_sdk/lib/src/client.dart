import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'package:powersync/powersync.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'connector.dart';
import 'core/result.dart';
import 'models/profile.dart';
import 'repositories/channel_repository.dart';
import 'repositories/message_repository.dart';
import 'repositories/profile_repository.dart';
import 'repositories/read_receipt_repository.dart';
import 'repositories/reaction_repository.dart';
import 'repositories/user_block_repository.dart';
import 'schema.dart';
import 'services/custom_event_service.dart';
import 'services/file_upload_service.dart';
import 'services/push_notification_service.dart';
import 'services/realtime_service.dart';

/// Main entry point for the Chat SDK.
/// Use [ChatClient.instance] to access the singleton instance.
class ChatClient {
  // Singleton instance
  static final ChatClient _instance = ChatClient._internal();
  static ChatClient get instance => _instance;

  late final PowerSyncDatabase _db;
  late final SupabaseClient _supabase;
  late String _powerSyncUrl;

  bool _isInitialized = false;
  bool _isConnected = false;

  // Repositories
  ChannelRepository? _channelRepository;
  MessageRepository? _messageRepository;
  ProfileRepository? _profileRepository;
  ReadReceiptRepository? _readReceiptRepository;
  ReactionRepository? _reactionRepository;
  UserBlockRepository? _userBlockRepository;

  // Services
  RealtimeService? _realtimeService;
  FileUploadService? _fileUploadService;
  PushNotificationService? _pushNotificationService;
  CustomEventService? _customEventService;

  // Current user
  Profile? _currentUser;

  ChatClient._internal();

  /// Whether the SDK has been initialized.
  bool get isInitialized => _isInitialized;

  /// Whether a user is currently connected.
  bool get isConnected => _isConnected;

  /// The current authenticated user profile.
  Profile? get currentUser => _currentUser;

  /// The current user ID, or throws if not connected.
  String get currentUserId {
    final user = _supabase.auth.currentUser;
    if (user == null) {
      throw StateError('No user connected. Call connectUser() first.');
    }
    return user.id;
  }

  /// Access to the PowerSync database (for advanced queries).
  PowerSyncDatabase get db {
    _ensureInitialized();
    return _db;
  }

  /// Access to the Supabase client (for auth and direct API calls).
  SupabaseClient get supabase {
    _ensureInitialized();
    return _supabase;
  }

  /// Repository for channel operations.
  ChannelRepository get channels {
    _ensureConnected();
    return _channelRepository!;
  }

  /// Repository for message operations.
  MessageRepository get messages {
    _ensureConnected();
    return _messageRepository!;
  }

  /// Repository for profile operations.
  ProfileRepository get profiles {
    _ensureConnected();
    return _profileRepository!;
  }

  /// Repository for read receipt operations.
  ReadReceiptRepository get readReceipts {
    _ensureConnected();
    return _readReceiptRepository!;
  }

  /// Repository for reaction operations.
  ReactionRepository get reactions {
    _ensureConnected();
    return _reactionRepository!;
  }

  /// Repository for user blocking operations.
  UserBlockRepository get blocks {
    _ensureConnected();
    return _userBlockRepository!;
  }

  /// Service for real-time features (presence, typing).
  RealtimeService get realtime {
    _ensureConnected();
    return _realtimeService!;
  }

  /// Service for file uploads to Supabase Storage.
  FileUploadService get files {
    _ensureConnected();
    return _fileUploadService!;
  }

  /// Service for push notification token and settings management.
  PushNotificationService get notifications {
    _ensureConnected();
    return _pushNotificationService!;
  }

  /// Service for custom application events (friend requests, etc.).
  ///
  /// Provides infrastructure for sending and receiving custom events.
  /// Applications should implement their own event handling logic.
  CustomEventService get customEvents {
    _ensureConnected();
    return _customEventService!;
  }

  /// Initialize the SDK. Must be called before any other operations.
  /// Typically called in main.dart before runApp().
  Future<void> initialize({
    required String supabaseUrl,
    required String supabaseAnonKey,
    required String powerSyncUrl,
  }) async {
    if (_isInitialized) return;

    _powerSyncUrl = powerSyncUrl;

    // Initialize Supabase
    await Supabase.initialize(url: supabaseUrl, anonKey: supabaseAnonKey);
    _supabase = Supabase.instance.client;

    // Initialize local database
    final dir = await getApplicationDocumentsDirectory();
    final path = join(dir.path, 'chat_sdk.db');

    _db = PowerSyncDatabase(schema: schema, path: path);
    await _db.initialize();

    _isInitialized = true;
  }

  /// Connect the current authenticated user and start syncing.
  /// The user must be signed in via Supabase Auth before calling this.
  Future<void> connectUser() async {
    _ensureInitialized();
    if (_isConnected) return;

    final user = _supabase.auth.currentUser;
    if (user == null) {
      throw StateError(
        'No authenticated user. Sign in via Supabase Auth first.',
      );
    }

    // Initialize repositories
    _channelRepository = ChannelRepository(_db, () => currentUserId);
    _messageRepository = MessageRepository(_db, () => currentUserId);
    _profileRepository = ProfileRepository(_db);
    _readReceiptRepository = ReadReceiptRepository(_db, () => currentUserId);
    _reactionRepository = ReactionRepository(_db, () => currentUserId);
    _userBlockRepository = UserBlockRepository(_db, () => currentUserId);

    // Initialize services
    _realtimeService = RealtimeService(_supabase, () => currentUserId);
    _fileUploadService = FileUploadService(_supabase, () => currentUserId);
    _pushNotificationService = PushNotificationService(_db, _supabase, () => currentUserId);
    _customEventService = CustomEventService(_supabase, () => currentUserId);

    // Connect PowerSync for offline-first sync
    final connector = SupabaseChatConnector(_supabase, _powerSyncUrl);
    _db.connect(connector: connector);

    // Load current user profile
    final profileResult = await _profileRepository!.getProfile(user.id);
    _currentUser = profileResult.valueOrNull;

    _isConnected = true;
  }

  /// Disconnect the current user and stop syncing.
  Future<void> disconnectUser() async {
    if (!_isConnected) return;

    // Cleanup services
    await _realtimeService?.dispose();
    _realtimeService = null;
    _fileUploadService = null;
    _pushNotificationService = null;
    _customEventService = null;

    // Disconnect PowerSync
    await _db.disconnect();

    // Clear repositories
    _channelRepository = null;
    _messageRepository = null;
    _profileRepository = null;
    _readReceiptRepository = null;
    _reactionRepository = null;
    _userBlockRepository = null;
    _currentUser = null;

    _isConnected = false;
  }

  /// Sign out the current user completely.
  /// This disconnects and signs out from Supabase Auth.
  Future<void> signOut() async {
    await disconnectUser();
    await _supabase.auth.signOut();
  }

  /// Listen to auth state changes.
  Stream<AuthState> get authStateChanges => _supabase.auth.onAuthStateChange;

  void _ensureInitialized() {
    if (!_isInitialized) {
      throw StateError('ChatClient not initialized. Call initialize() first.');
    }
  }

  void _ensureConnected() {
    _ensureInitialized();
    if (!_isConnected) {
      throw StateError('No user connected. Call connectUser() first.');
    }
  }
}
