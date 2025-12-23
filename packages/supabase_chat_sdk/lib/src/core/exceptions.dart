/// Base exception class for all Chat SDK errors.
/// All specific exceptions extend this class.
sealed class ChatException implements Exception {
  final String message;
  final Object? originalError;
  final StackTrace? stackTrace;

  const ChatException(this.message, {this.originalError, this.stackTrace});

  @override
  String toString() => '$runtimeType: $message';
}

/// Thrown when SDK is not properly initialized.
class NotInitializedException extends ChatException {
  const NotInitializedException([
    super.message = 'ChatClient is not initialized. Call initialize() first.',
  ]);
}

/// Thrown when user is not connected.
class NotConnectedException extends ChatException {
  const NotConnectedException([
    super.message = 'No user connected. Call connectUser() first.',
  ]);
}

/// Thrown when authentication fails or user is not authenticated.
class AuthException extends ChatException {
  final AuthErrorCode code;

  const AuthException(
    super.message, {
    this.code = AuthErrorCode.unknown,
    super.originalError,
    super.stackTrace,
  });

  factory AuthException.notAuthenticated() => const AuthException(
        'No authenticated user. Sign in via Supabase Auth first.',
        code: AuthErrorCode.notAuthenticated,
      );

  factory AuthException.sessionExpired() => const AuthException(
        'Session expired. Please sign in again.',
        code: AuthErrorCode.sessionExpired,
      );

  factory AuthException.invalidCredentials() => const AuthException(
        'Invalid email or password.',
        code: AuthErrorCode.invalidCredentials,
      );
}

enum AuthErrorCode {
  unknown,
  notAuthenticated,
  sessionExpired,
  invalidCredentials,
  emailNotConfirmed,
  userNotFound,
}

/// Thrown when a network operation fails.
class NetworkException extends ChatException {
  final int? statusCode;
  final bool isTimeout;
  final bool isOffline;

  const NetworkException(
    super.message, {
    this.statusCode,
    this.isTimeout = false,
    this.isOffline = false,
    super.originalError,
    super.stackTrace,
  });

  factory NetworkException.timeout([String? operation]) => NetworkException(
        'Request timed out${operation != null ? ' during $operation' : ''}.',
        isTimeout: true,
      );

  factory NetworkException.offline() => const NetworkException(
        'No internet connection.',
        isOffline: true,
      );

  factory NetworkException.serverError(int statusCode, [String? message]) =>
      NetworkException(
        message ?? 'Server error occurred.',
        statusCode: statusCode,
      );

  bool get isRetryable => isTimeout || isOffline || (statusCode ?? 0) >= 500;
}

/// Thrown when data validation fails.
class ValidationException extends ChatException {
  final String? field;

  const ValidationException(
    super.message, {
    this.field,
    super.originalError,
  });

  factory ValidationException.required(String field) => ValidationException(
        '$field is required.',
        field: field,
      );

  factory ValidationException.invalid(String field, [String? reason]) =>
      ValidationException(
        '$field is invalid${reason != null ? ': $reason' : ''}.',
        field: field,
      );
}

/// Thrown when a requested resource is not found.
class NotFoundException extends ChatException {
  final String resourceType;
  final String? resourceId;

  const NotFoundException(
    this.resourceType, {
    this.resourceId,
    super.originalError,
  }) : super('$resourceType not found${resourceId != null ? ': $resourceId' : ''}.');

  factory NotFoundException.channel(String channelId) => NotFoundException(
        'Channel',
        resourceId: channelId,
      );

  factory NotFoundException.message(String messageId) => NotFoundException(
        'Message',
        resourceId: messageId,
      );

  factory NotFoundException.user(String userId) => NotFoundException(
        'User',
        resourceId: userId,
      );
}

/// Thrown when user doesn't have permission for an action.
class PermissionException extends ChatException {
  final String action;

  const PermissionException(
    this.action, {
    super.originalError,
  }) : super('Permission denied: $action');

  factory PermissionException.notMember() => const PermissionException(
        'You are not a member of this channel.',
      );

  factory PermissionException.notOwner() => const PermissionException(
        'Only the message owner can perform this action.',
      );

  factory PermissionException.notAdmin() => const PermissionException(
        'Only channel admins can perform this action.',
      );
}

/// Thrown when sync operations fail.
class SyncException extends ChatException {
  final SyncErrorType type;
  final List<String>? failedOperations;

  const SyncException(
    super.message, {
    this.type = SyncErrorType.unknown,
    this.failedOperations,
    super.originalError,
    super.stackTrace,
  });

  factory SyncException.uploadFailed(Object? error) => SyncException(
        'Failed to upload local changes.',
        type: SyncErrorType.uploadFailed,
        originalError: error,
      );

  factory SyncException.downloadFailed(Object? error) => SyncException(
        'Failed to download remote changes.',
        type: SyncErrorType.downloadFailed,
        originalError: error,
      );

  factory SyncException.conflict(String details) => SyncException(
        'Sync conflict: $details',
        type: SyncErrorType.conflict,
      );

  bool get hasFailedOperations =>
      failedOperations != null && failedOperations!.isNotEmpty;
}

enum SyncErrorType {
  unknown,
  uploadFailed,
  downloadFailed,
  conflict,
  schemaOutdated,
}

/// Thrown when a database operation fails.
class DatabaseException extends ChatException {
  const DatabaseException(
    super.message, {
    super.originalError,
    super.stackTrace,
  });

  factory DatabaseException.queryFailed(String query, Object? error) =>
      DatabaseException(
        'Database query failed.',
        originalError: error,
      );

  factory DatabaseException.writeFailed(String table, Object? error) =>
      DatabaseException(
        'Failed to write to $table.',
        originalError: error,
      );
}

/// Thrown when realtime operations fail.
class RealtimeException extends ChatException {
  final String? channelId;

  const RealtimeException(
    super.message, {
    this.channelId,
    super.originalError,
    super.stackTrace,
  });

  factory RealtimeException.connectionFailed(String channelId, Object? error) =>
      RealtimeException(
        'Failed to establish realtime connection for channel: $channelId',
        channelId: channelId,
        originalError: error,
      );

  factory RealtimeException.subscriptionFailed(String channelId, [Object? error]) =>
      RealtimeException(
        'Failed to subscribe to channel: $channelId',
        channelId: channelId,
        originalError: error,
      );

  factory RealtimeException.channelError(String channelId, Object? error) =>
      RealtimeException(
        'Channel error on $channelId',
        channelId: channelId,
        originalError: error,
      );

  factory RealtimeException.presenceFailed(String channelId, Object? error) =>
      RealtimeException(
        'Presence tracking failed on $channelId',
        channelId: channelId,
        originalError: error,
      );

  factory RealtimeException.broadcastFailed(String channelId, Object? error) =>
      RealtimeException(
        'Broadcast failed on $channelId',
        channelId: channelId,
        originalError: error,
      );
}
