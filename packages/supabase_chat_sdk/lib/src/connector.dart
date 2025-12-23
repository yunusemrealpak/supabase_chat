import 'dart:async';
import 'dart:math';

import 'package:powersync/powersync.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/exceptions.dart';

/// Configuration for retry behavior.
class RetryConfig {
  /// Maximum number of retry attempts per operation.
  final int maxRetries;

  /// Base delay between retries (will be multiplied by backoff factor).
  final Duration baseDelay;

  /// Maximum delay between retries.
  final Duration maxDelay;

  /// Backoff multiplier for exponential backoff.
  final double backoffFactor;

  /// Whether to add jitter to retry delays.
  final bool useJitter;

  const RetryConfig({
    this.maxRetries = 3,
    this.baseDelay = const Duration(seconds: 1),
    this.maxDelay = const Duration(seconds: 30),
    this.backoffFactor = 2.0,
    this.useJitter = true,
  });

  /// Calculate delay for a given attempt number (0-indexed).
  Duration delayForAttempt(int attempt) {
    var delay = baseDelay * pow(backoffFactor, attempt);
    if (delay > maxDelay) delay = maxDelay;

    if (useJitter) {
      // Add random jitter up to 25% of the delay
      final jitter = Random().nextDouble() * 0.25 * delay.inMilliseconds;
      delay = Duration(milliseconds: delay.inMilliseconds + jitter.toInt());
    }

    return delay;
  }
}

/// Callback for when an operation fails.
typedef OperationErrorCallback = void Function(
  String table,
  String id,
  Object error,
  int attempt,
);

/// Callback for when an operation succeeds after retry.
typedef OperationSuccessCallback = void Function(
  String table,
  String id,
);

/// PowerSync backend connector for Supabase with retry logic.
/// Handles authentication credentials and CRUD operations upload.
class SupabaseChatConnector extends PowerSyncBackendConnector {
  final SupabaseClient _supabase;
  final String _powerSyncUrl;
  final RetryConfig retryConfig;

  /// Called when an operation fails (before retry or after max retries).
  OperationErrorCallback? onOperationError;

  /// Called when an operation succeeds.
  OperationSuccessCallback? onOperationSuccess;

  /// Track failed operations for later retry.
  final Map<String, _FailedOperation> _failedOperations = {};

  SupabaseChatConnector(
    this._supabase,
    this._powerSyncUrl, {
    this.retryConfig = const RetryConfig(),
    this.onOperationError,
    this.onOperationSuccess,
  });

  /// Get list of currently failed operations.
  List<({String table, String id, Object error, int attempts})> get failedOperations {
    return _failedOperations.entries
        .map((e) => (
              table: e.value.table,
              id: e.key,
              error: e.value.lastError,
              attempts: e.value.attempts,
            ))
        .toList();
  }

  /// Check if there are any failed operations.
  bool get hasFailedOperations => _failedOperations.isNotEmpty;

  /// Clear failed operations (e.g., after manual resolution).
  void clearFailedOperations() {
    _failedOperations.clear();
  }

  @override
  Future<PowerSyncCredentials?> fetchCredentials() async {
    final session = _supabase.auth.currentSession;
    if (session == null) return null;

    // Check if token is expired
    if (_isTokenExpired(session)) {
      try {
        // Attempt to refresh the session
        final response = await _supabase.auth.refreshSession();
        if (response.session == null) return null;

        return PowerSyncCredentials(
          endpoint: _powerSyncUrl,
          token: response.session!.accessToken,
        );
      } catch (e) {
        // If refresh fails, return null to trigger re-authentication
        return null;
      }
    }

    return PowerSyncCredentials(
      endpoint: _powerSyncUrl,
      token: session.accessToken,
    );
  }

  bool _isTokenExpired(Session session) {
    if (session.expiresAt == null) return false;
    final expiresAt = DateTime.fromMillisecondsSinceEpoch(
      session.expiresAt! * 1000,
    );
    // Consider expired if less than 1 minute remaining
    return DateTime.now().isAfter(expiresAt.subtract(const Duration(minutes: 1)));
  }

  @override
  Future<void> uploadData(PowerSyncDatabase database) async {
    final transaction = await database.getCrudBatch();
    if (transaction == null) return;

    final failedOps = <CrudEntry>[];

    try {
      for (var op in transaction.crud) {
        final success = await _processOperationWithRetry(op);
        if (!success) {
          failedOps.add(op);
        }
      }

      // Complete the transaction even if some operations failed
      // Failed operations are tracked separately for retry
      await transaction.complete();

      // If there are failed operations, throw to notify PowerSync
      if (failedOps.isNotEmpty) {
        throw SyncException(
          'Failed to sync ${failedOps.length} operation(s)',
          failedOperations: failedOps.map((op) => op.id).toList(),
        );
      }
    } catch (e) {
      // Check if it's our SyncException with failed operations
      if (e is SyncException) {
        rethrow;
      }
      // For other errors, PowerSync will retry automatically
      rethrow;
    }
  }

  /// Process a single operation with retry logic.
  Future<bool> _processOperationWithRetry(CrudEntry op) async {
    for (var attempt = 0; attempt <= retryConfig.maxRetries; attempt++) {
      try {
        await _processOperation(op);

        // Operation succeeded - remove from failed list if present
        _failedOperations.remove(op.id);
        onOperationSuccess?.call(op.table, op.id);

        return true;
      } catch (e) {
        // Determine if error is retryable
        if (!_isRetryableError(e)) {
          // Non-retryable error - log and move on
          _trackFailedOperation(op, e, attempt + 1);
          onOperationError?.call(op.table, op.id, e, attempt + 1);
          return false;
        }

        // Notify about the error
        onOperationError?.call(op.table, op.id, e, attempt + 1);

        // If this was the last attempt, mark as failed
        if (attempt == retryConfig.maxRetries) {
          _trackFailedOperation(op, e, attempt + 1);
          return false;
        }

        // Wait before retry
        final delay = retryConfig.delayForAttempt(attempt);
        await Future.delayed(delay);
      }
    }

    return false;
  }

  void _trackFailedOperation(CrudEntry op, Object error, int attempts) {
    _failedOperations[op.id] = _FailedOperation(
      table: op.table,
      lastError: error,
      attempts: attempts,
      lastAttemptAt: DateTime.now(),
    );
  }

  /// Determine if an error is retryable.
  bool _isRetryableError(Object error) {
    // Network errors are retryable
    if (error is NetworkException) return true;

    // PostgrestException - check the code
    if (error is PostgrestException) {
      // Rate limiting
      if (error.code == '429') return true;

      // Server errors are retryable
      if (error.code?.startsWith('5') ?? false) return true;

      // Conflict errors (might be temporary)
      if (error.code == '409') return true;

      // Timeout errors
      if (error.code == '408') return true;

      // These are not retryable:
      // - 400 Bad Request
      // - 401 Unauthorized
      // - 403 Forbidden
      // - 404 Not Found
      // - 422 Unprocessable Entity
      return false;
    }

    // Socket/IO errors are retryable
    final errorStr = error.toString().toLowerCase();
    if (errorStr.contains('socket') ||
        errorStr.contains('timeout') ||
        errorStr.contains('connection') ||
        errorStr.contains('network')) {
      return true;
    }

    // Default to not retryable
    return false;
  }

  Future<void> _processOperation(CrudEntry op) async {
    final table = op.table;
    final id = op.id;
    final data = op.opData;

    // Filter out local-only columns that shouldn't be synced to Supabase
    final syncData = _filterLocalOnlyColumns(table, data);

    switch (op.op) {
      case UpdateType.put:
        // Insert or update (upsert)
        await _supabase.from(table).upsert({...?syncData, 'id': id});
        break;

      case UpdateType.patch:
        // Partial update
        if (syncData != null && syncData.isNotEmpty) {
          await _supabase.from(table).update(syncData).eq('id', id);
        }
        break;

      case UpdateType.delete:
        await _supabase.from(table).delete().eq('id', id);
        break;
    }
  }

  /// Filter out columns that are local-only and shouldn't be synced.
  Map<String, dynamic>? _filterLocalOnlyColumns(
    String table,
    Map<String, dynamic>? data,
  ) {
    if (data == null) return null;

    // Local-only columns per table
    const localOnlyColumns = {
      'messages': ['status', 'send_attempts', 'error_message'],
    };

    final columnsToRemove = localOnlyColumns[table] ?? [];
    if (columnsToRemove.isEmpty) return data;

    return Map.fromEntries(
      data.entries.where((e) => !columnsToRemove.contains(e.key)),
    );
  }
}

/// Tracks a failed operation for later retry.
class _FailedOperation {
  final String table;
  final Object lastError;
  final int attempts;
  final DateTime lastAttemptAt;

  _FailedOperation({
    required this.table,
    required this.lastError,
    required this.attempts,
    required this.lastAttemptAt,
  });
}
