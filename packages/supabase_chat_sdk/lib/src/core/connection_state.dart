import 'dart:async';

/// Represents the current connection state of the SDK.
enum ConnectionStatus {
  /// Not connected to any services.
  disconnected,

  /// Attempting to establish connection.
  connecting,

  /// Fully connected and syncing.
  connected,

  /// Connection lost, attempting to reconnect.
  reconnecting,

  /// Connection failed after all retry attempts.
  failed;

  bool get isConnected => this == connected;
  bool get isConnecting => this == connecting || this == reconnecting;
  bool get isDisconnected => this == disconnected || this == failed;
}

/// Detailed connection state including sync status.
class ConnectionState {
  final ConnectionStatus status;
  final bool isSyncing;
  final DateTime? lastSyncedAt;
  final String? errorMessage;
  final int reconnectAttempts;

  const ConnectionState({
    this.status = ConnectionStatus.disconnected,
    this.isSyncing = false,
    this.lastSyncedAt,
    this.errorMessage,
    this.reconnectAttempts = 0,
  });

  ConnectionState copyWith({
    ConnectionStatus? status,
    bool? isSyncing,
    DateTime? lastSyncedAt,
    String? errorMessage,
    int? reconnectAttempts,
  }) {
    return ConnectionState(
      status: status ?? this.status,
      isSyncing: isSyncing ?? this.isSyncing,
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
      errorMessage: errorMessage ?? this.errorMessage,
      reconnectAttempts: reconnectAttempts ?? this.reconnectAttempts,
    );
  }

  @override
  String toString() =>
      'ConnectionState(status: $status, isSyncing: $isSyncing, reconnectAttempts: $reconnectAttempts)';
}

/// Manages connection state and provides reactive updates.
class ConnectionStateNotifier {
  final _controller = StreamController<ConnectionState>.broadcast();
  ConnectionState _state = const ConnectionState();

  /// Current connection state.
  ConnectionState get state => _state;

  /// Stream of connection state changes.
  Stream<ConnectionState> get stream => _controller.stream;

  /// Whether currently connected.
  bool get isConnected => _state.status.isConnected;

  /// Whether currently syncing data.
  bool get isSyncing => _state.isSyncing;

  /// Update the connection status.
  void updateStatus(ConnectionStatus status, {String? errorMessage}) {
    _state = _state.copyWith(
      status: status,
      errorMessage: errorMessage,
      reconnectAttempts:
          status == ConnectionStatus.reconnecting
              ? _state.reconnectAttempts + 1
              : (status == ConnectionStatus.connected ? 0 : _state.reconnectAttempts),
    );
    _controller.add(_state);
  }

  /// Update sync status.
  void updateSyncStatus(bool isSyncing) {
    _state = _state.copyWith(
      isSyncing: isSyncing,
      lastSyncedAt: isSyncing ? null : DateTime.now(),
    );
    _controller.add(_state);
  }

  /// Mark as connected.
  void connected() => updateStatus(ConnectionStatus.connected);

  /// Mark as disconnected.
  void disconnected() => updateStatus(ConnectionStatus.disconnected);

  /// Mark as connecting.
  void connecting() => updateStatus(ConnectionStatus.connecting);

  /// Mark as reconnecting.
  void reconnecting() => updateStatus(ConnectionStatus.reconnecting);

  /// Mark as failed.
  void failed(String error) =>
      updateStatus(ConnectionStatus.failed, errorMessage: error);

  /// Dispose resources.
  void dispose() {
    _controller.close();
  }
}
