import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/exceptions.dart';

/// Represents a user's presence state in a channel.
class UserPresenceState {
  final String userId;
  final bool isOnline;
  final DateTime? lastSeen;
  final Map<String, dynamic>? metadata;

  const UserPresenceState({
    required this.userId,
    required this.isOnline,
    this.lastSeen,
    this.metadata,
  });

  factory UserPresenceState.fromPayload(Map<String, dynamic> data) {
    return UserPresenceState(
      userId: data['user_id'] as String? ?? '',
      isOnline: true,
      lastSeen: DateTime.now(),
      metadata: data,
    );
  }

  UserPresenceState copyWith({
    String? userId,
    bool? isOnline,
    DateTime? lastSeen,
    Map<String, dynamic>? metadata,
  }) {
    return UserPresenceState(
      userId: userId ?? this.userId,
      isOnline: isOnline ?? this.isOnline,
      lastSeen: lastSeen ?? this.lastSeen,
      metadata: metadata ?? this.metadata,
    );
  }
}

/// Represents a typing indicator event.
class TypingEvent {
  final String userId;
  final bool isTyping;
  final DateTime timestamp;

  const TypingEvent({
    required this.userId,
    required this.isTyping,
    required this.timestamp,
  });
}

/// Channel connection status.
enum ChannelStatus {
  disconnected,
  connecting,
  connected,
  error,
}

/// Represents the status of a realtime channel.
class ChannelState {
  final String channelId;
  final ChannelStatus status;
  final String? errorMessage;
  final int reconnectAttempts;

  const ChannelState({
    required this.channelId,
    this.status = ChannelStatus.disconnected,
    this.errorMessage,
    this.reconnectAttempts = 0,
  });

  ChannelState copyWith({
    String? channelId,
    ChannelStatus? status,
    String? errorMessage,
    int? reconnectAttempts,
  }) {
    return ChannelState(
      channelId: channelId ?? this.channelId,
      status: status ?? this.status,
      errorMessage: errorMessage ?? this.errorMessage,
      reconnectAttempts: reconnectAttempts ?? this.reconnectAttempts,
    );
  }

  bool get isConnected => status == ChannelStatus.connected;
  bool get hasError => status == ChannelStatus.error;
}

/// Configuration for realtime reconnection behavior.
class RealtimeConfig {
  /// Maximum number of reconnection attempts.
  final int maxReconnectAttempts;

  /// Base delay between reconnection attempts.
  final Duration baseReconnectDelay;

  /// Maximum delay between reconnection attempts.
  final Duration maxReconnectDelay;

  /// Typing indicator timeout in milliseconds.
  final int typingTimeoutMs;

  const RealtimeConfig({
    this.maxReconnectAttempts = 5,
    this.baseReconnectDelay = const Duration(seconds: 1),
    this.maxReconnectDelay = const Duration(seconds: 30),
    this.typingTimeoutMs = 5000,
  });

  Duration delayForAttempt(int attempt) {
    var delayMs = baseReconnectDelay.inMilliseconds * (1 << attempt);
    if (delayMs > maxReconnectDelay.inMilliseconds) {
      delayMs = maxReconnectDelay.inMilliseconds;
    }
    return Duration(milliseconds: delayMs);
  }
}

/// Service for managing real-time ephemeral events.
/// Handles presence (online/offline) and typing indicators via Supabase Realtime.
class RealtimeService {
  final SupabaseClient _supabase;
  final String Function() _getCurrentUserId;
  final RealtimeConfig config;

  final Map<String, RealtimeChannel> _channels = {};
  final Map<String, ChannelState> _channelStates = {};
  final Map<String, StreamController<List<UserPresenceState>>> _presenceControllers = {};
  final Map<String, StreamController<List<TypingEvent>>> _typingControllers = {};
  final Map<String, StreamController<ChannelState>> _stateControllers = {};
  final Map<String, Timer> _typingTimers = {};
  final Map<String, Timer> _reconnectTimers = {};

  /// Stream of all realtime errors.
  final _errorController = StreamController<RealtimeException>.broadcast();

  RealtimeService(
    this._supabase,
    this._getCurrentUserId, {
    this.config = const RealtimeConfig(),
  });

  /// Stream of realtime errors.
  Stream<RealtimeException> get errors => _errorController.stream;

  /// Get current state of a channel.
  ChannelState? getChannelState(String channelId) => _channelStates[channelId];

  /// Watch channel state changes.
  Stream<ChannelState> watchChannelState(String channelId) {
    _stateControllers[channelId] ??= StreamController<ChannelState>.broadcast();
    return _stateControllers[channelId]!.stream;
  }

  /// Join a channel's presence and start tracking.
  Future<void> joinChannel(String channelId) async {
    if (_channels.containsKey(channelId)) return;

    _updateChannelState(channelId, ChannelStatus.connecting);

    try {
      final channel = _supabase.channel('chat:$channelId');

      // Setup presence tracking
      channel.onPresenceSync((_) {
        _handlePresenceSync(channelId);
      });

      channel.onPresenceJoin((payload) {
        _handlePresenceJoin(channelId, payload);
      });

      channel.onPresenceLeave((payload) {
        _handlePresenceLeave(channelId, payload);
      });

      // Setup typing broadcast
      channel.onBroadcast(
        event: 'typing',
        callback: (payload) {
          _handleTypingEvent(channelId, payload);
        },
      );

      // Subscribe and track presence
      channel.subscribe((status, error) {
        if (status == RealtimeSubscribeStatus.subscribed) {
          _updateChannelState(channelId, ChannelStatus.connected);
          _resetReconnectAttempts(channelId);

          // Track user presence
          _trackPresence(channel, channelId);
        } else if (status == RealtimeSubscribeStatus.closed) {
          _handleChannelClosed(channelId);
        } else if (status == RealtimeSubscribeStatus.channelError) {
          _handleChannelError(
            channelId,
            RealtimeException.channelError(channelId, error),
          );
        }
      });

      _channels[channelId] = channel;
    } catch (e, st) {
      final error = RealtimeException.connectionFailed(channelId, e);
      _handleChannelError(channelId, error);
      rethrow;
    }
  }

  Future<void> _trackPresence(RealtimeChannel channel, String channelId) async {
    try {
      await channel.track({
        'user_id': _getCurrentUserId(),
        'online_at': DateTime.now().toIso8601String(),
      });
    } catch (e) {
      _emitError(RealtimeException.presenceFailed(channelId, e));
    }
  }

  void _handleChannelClosed(String channelId) {
    final state = _channelStates[channelId];
    if (state == null) return;

    // Don't reconnect if we're already at max attempts
    if (state.reconnectAttempts >= config.maxReconnectAttempts) {
      _updateChannelState(
        channelId,
        ChannelStatus.error,
        errorMessage: 'Maximum reconnection attempts reached',
      );
      return;
    }

    // Schedule reconnection
    _scheduleReconnect(channelId);
  }

  void _handleChannelError(String channelId, RealtimeException error) {
    _emitError(error);

    final state = _channelStates[channelId];
    if (state == null) return;

    // Check if we should attempt reconnection
    if (state.reconnectAttempts < config.maxReconnectAttempts) {
      _scheduleReconnect(channelId);
    } else {
      _updateChannelState(
        channelId,
        ChannelStatus.error,
        errorMessage: error.message,
      );
    }
  }

  void _scheduleReconnect(String channelId) {
    // Cancel any existing reconnect timer
    _reconnectTimers[channelId]?.cancel();

    final state = _channelStates[channelId];
    if (state == null) return;

    final attempt = state.reconnectAttempts;
    final delay = config.delayForAttempt(attempt);

    _updateChannelState(
      channelId,
      ChannelStatus.connecting,
      reconnectAttempts: attempt + 1,
    );

    _reconnectTimers[channelId] = Timer(delay, () {
      _reconnectChannel(channelId);
    });
  }

  Future<void> _reconnectChannel(String channelId) async {
    // Remove old channel
    final oldChannel = _channels.remove(channelId);
    if (oldChannel != null) {
      try {
        await _supabase.removeChannel(oldChannel);
      } catch (_) {
        // Ignore errors during cleanup
      }
    }

    // Attempt to rejoin
    try {
      await joinChannel(channelId);
    } catch (e) {
      // Error is already handled in joinChannel
    }
  }

  void _updateChannelState(
    String channelId,
    ChannelStatus status, {
    String? errorMessage,
    int? reconnectAttempts,
  }) {
    final current = _channelStates[channelId];
    final newState = ChannelState(
      channelId: channelId,
      status: status,
      errorMessage: errorMessage,
      reconnectAttempts: reconnectAttempts ?? current?.reconnectAttempts ?? 0,
    );

    _channelStates[channelId] = newState;

    final controller = _stateControllers[channelId];
    if (controller != null && !controller.isClosed) {
      controller.add(newState);
    }
  }

  void _resetReconnectAttempts(String channelId) {
    final state = _channelStates[channelId];
    if (state != null && state.reconnectAttempts > 0) {
      _channelStates[channelId] = state.copyWith(reconnectAttempts: 0);
    }
    _reconnectTimers[channelId]?.cancel();
    _reconnectTimers.remove(channelId);
  }

  void _emitError(RealtimeException error) {
    if (!_errorController.isClosed) {
      _errorController.add(error);
    }
  }

  /// Leave a channel's presence.
  Future<void> leaveChannel(String channelId) async {
    // Cancel reconnect timer
    _reconnectTimers[channelId]?.cancel();
    _reconnectTimers.remove(channelId);

    final channel = _channels.remove(channelId);
    if (channel != null) {
      try {
        await channel.untrack();
        await _supabase.removeChannel(channel);
      } catch (e) {
        _emitError(RealtimeException('Failed to leave channel: $channelId', originalError: e));
      }
    }

    _channelStates.remove(channelId);

    _presenceControllers[channelId]?.close();
    _presenceControllers.remove(channelId);

    _typingControllers[channelId]?.close();
    _typingControllers.remove(channelId);

    _stateControllers[channelId]?.close();
    _stateControllers.remove(channelId);

    _typingTimers[channelId]?.cancel();
    _typingTimers.remove(channelId);
  }

  /// Watch presence states in a channel.
  Stream<List<UserPresenceState>> watchPresence(String channelId) {
    _presenceControllers[channelId] ??=
        StreamController<List<UserPresenceState>>.broadcast();
    return _presenceControllers[channelId]!.stream;
  }

  /// Watch typing indicators in a channel.
  Stream<List<TypingEvent>> watchTyping(String channelId) {
    _typingControllers[channelId] ??=
        StreamController<List<TypingEvent>>.broadcast();
    return _typingControllers[channelId]!.stream;
  }

  /// Send a typing indicator to the channel.
  /// Includes debouncing to prevent excessive network traffic.
  Future<void> sendTypingIndicator(String channelId, bool isTyping) async {
    final channel = _channels[channelId];
    if (channel == null) return;

    final state = _channelStates[channelId];
    if (state == null || !state.isConnected) return;

    // Cancel existing timer
    _typingTimers[channelId]?.cancel();

    try {
      if (isTyping) {
        // Send typing start
        await channel.sendBroadcastMessage(
          event: 'typing',
          payload: {
            'user_id': _getCurrentUserId(),
            'is_typing': true,
            'timestamp': DateTime.now().toIso8601String(),
          },
        );

        // Auto-stop typing after timeout
        _typingTimers[channelId] = Timer(
          Duration(milliseconds: config.typingTimeoutMs),
          () => sendTypingIndicator(channelId, false),
        );
      } else {
        await channel.sendBroadcastMessage(
          event: 'typing',
          payload: {
            'user_id': _getCurrentUserId(),
            'is_typing': false,
            'timestamp': DateTime.now().toIso8601String(),
          },
        );
      }
    } catch (e) {
      _emitError(RealtimeException.broadcastFailed(channelId, e));
    }
  }

  void _handlePresenceSync(String channelId) {
    final channel = _channels[channelId];
    if (channel == null) return;

    try {
      final presences = channel.presenceState();
      final states = <UserPresenceState>[];

      for (final entry in presences) {
        for (final presence in entry.presences) {
          final data = presence.payload;
          final userId = data['user_id'] as String?;
          if (userId != null) {
            states.add(UserPresenceState.fromPayload(data));
          }
        }
      }

      final controller = _presenceControllers[channelId];
      if (controller != null && !controller.isClosed) {
        controller.add(states);
      }
    } catch (e) {
      _emitError(RealtimeException.presenceFailed(channelId, e));
    }
  }

  void _handlePresenceJoin(
    String channelId,
    RealtimePresenceJoinPayload payload,
  ) {
    _handlePresenceSync(channelId);
  }

  void _handlePresenceLeave(
    String channelId,
    RealtimePresenceLeavePayload payload,
  ) {
    _handlePresenceSync(channelId);
  }

  void _handleTypingEvent(String channelId, Map<String, dynamic> payload) {
    final userId = payload['user_id'] as String?;
    final isTyping = payload['is_typing'] as bool? ?? false;
    final timestamp =
        DateTime.tryParse(payload['timestamp'] as String? ?? '') ??
            DateTime.now();

    if (userId == null || userId == _getCurrentUserId()) return;

    final event = TypingEvent(
      userId: userId,
      isTyping: isTyping,
      timestamp: timestamp,
    );

    // Get current typing users and update
    final controller = _typingControllers[channelId];
    if (controller != null && !controller.isClosed) {
      controller.add([event]);
    }
  }

  /// Get list of online users in a channel.
  List<String> getOnlineUsers(String channelId) {
    final channel = _channels[channelId];
    if (channel == null) return [];

    try {
      final presences = channel.presenceState();
      final onlineUsers = <String>[];

      for (final entry in presences) {
        for (final presence in entry.presences) {
          final userId = presence.payload['user_id'] as String?;
          if (userId != null) {
            onlineUsers.add(userId);
          }
        }
      }

      return onlineUsers;
    } catch (e) {
      _emitError(RealtimeException.presenceFailed(channelId, e));
      return [];
    }
  }

  /// Check if a specific user is online in a channel.
  bool isUserOnline(String channelId, String userId) {
    return getOnlineUsers(channelId).contains(userId);
  }

  /// Force reconnect all channels.
  Future<void> reconnectAll() async {
    final channelIds = _channels.keys.toList();
    for (final channelId in channelIds) {
      _resetReconnectAttempts(channelId);
      await _reconnectChannel(channelId);
    }
  }

  /// Dispose all resources.
  Future<void> dispose() async {
    // Cancel all timers first
    for (final timer in _typingTimers.values) {
      timer.cancel();
    }
    _typingTimers.clear();

    for (final timer in _reconnectTimers.values) {
      timer.cancel();
    }
    _reconnectTimers.clear();

    // Leave all channels
    for (final channelId in _channels.keys.toList()) {
      await leaveChannel(channelId);
    }

    // Close error stream
    await _errorController.close();
  }
}
