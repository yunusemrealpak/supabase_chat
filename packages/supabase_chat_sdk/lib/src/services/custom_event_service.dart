import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/exceptions.dart';
import '../core/result.dart';
import '../models/custom_event.dart';

/// Service for sending and receiving custom application events.
///
/// This service provides infrastructure for custom events like friend requests,
/// game invites, or any application-specific notifications. The SDK does not
/// implement specific event logic - applications should define their own event
/// types and handle them accordingly.
///
/// Example usage:
/// ```dart
/// // Send a friend request event
/// await ChatClient.instance.customEvents.sendEvent(
///   toUserId: 'user-123',
///   eventType: 'friend_request',
///   data: {'message': 'Let\'s be friends!'},
/// );
///
/// // Listen for friend requests
/// ChatClient.instance.customEvents
///   .watchEvents(eventType: 'friend_request')
///   .listen((event) {
///     // Handle the friend request
///     print('Friend request from ${event.fromUserId}');
///   });
/// ```
class CustomEventService {
  final SupabaseClient _supabase;
  final String Function() _getCurrentUserId;

  CustomEventService(this._supabase, this._getCurrentUserId);

  /// Send a custom event to a specific user.
  ///
  /// [toUserId] - The recipient user ID
  /// [eventType] - Application-defined event type (e.g., 'friend_request')
  /// [data] - Optional custom payload data
  Future<Result<CustomEvent>> sendEvent({
    required String toUserId,
    required String eventType,
    Map<String, dynamic>? data,
  }) async {
    // Validate inputs
    if (eventType.trim().isEmpty) {
      return Result.failure(
        const ValidationException('Event type cannot be empty'),
      );
    }

    if (toUserId == _getCurrentUserId()) {
      return Result.failure(
        const ValidationException('Cannot send event to yourself'),
      );
    }

    try {
      final response = await _supabase
          .from('custom_events')
          .insert({
            'event_type': eventType,
            'from_user_id': _getCurrentUserId(),
            'to_user_id': toUserId,
            'payload': data ?? {},
          })
          .select()
          .single();

      return Result.success(CustomEvent.fromRow(response));
    } catch (e) {
      return Result.failure(
        DatabaseException.writeFailed('custom_events', e),
      );
    }
  }

  /// Watch custom events for the current user in real-time.
  ///
  /// [eventType] - Optional filter by event type
  ///
  /// Returns a stream of events as they arrive. The stream will emit
  /// new events in real-time using Supabase Realtime.
  Stream<CustomEvent> watchEvents({String? eventType}) {
    try {
      final query = _supabase
          .from('custom_events')
          .stream(primaryKey: ['id'])
          .eq('to_user_id', _getCurrentUserId())
          .order('created_at', ascending: false);

      return query.asyncExpand((rows) async* {
        for (final row in rows) {
          final event = CustomEvent.fromRow(row);
          if (eventType == null || event.eventType == eventType) {
            yield event;
          }
        }
      });
    } catch (e) {
      // Return empty stream on error
      return Stream.empty();
    }
  }

  /// Get pending events for the current user.
  ///
  /// [eventType] - Optional filter by event type
  /// [limit] - Maximum number of events to retrieve (default: 50)
  Future<Result<List<CustomEvent>>> getPendingEvents({
    String? eventType,
    int limit = 50,
  }) async {
    try {
      // Stream API only supports single .eq() call
      // Apply eventType filter in Dart instead
      final query = _supabase
          .from('custom_events')
          .stream(primaryKey: ['id'])
          .eq('to_user_id', _getCurrentUserId())
          .order('created_at', ascending: false)
          .limit(limit);

      // Get first emitted value from stream
      final rows = await query.first;

      // Filter by event type in Dart if needed
      final filteredRows = eventType != null
          ? rows.where((row) => row['event_type'] == eventType).toList()
          : rows;

      final events =
          filteredRows.map((row) => CustomEvent.fromRow(row)).toList();

      return Result.success(events);
    } catch (e) {
      return Result.failure(
        DatabaseException.queryFailed('getPendingEvents', e),
      );
    }
  }

  /// Get events sent by the current user.
  ///
  /// [eventType] - Optional filter by event type
  /// [limit] - Maximum number of events to retrieve (default: 50)
  Future<Result<List<CustomEvent>>> getSentEvents({
    String? eventType,
    int limit = 50,
  }) async {
    try {
      // Stream API only supports single .eq() call
      // Apply eventType filter in Dart instead
      final query = _supabase
          .from('custom_events')
          .stream(primaryKey: ['id'])
          .eq('from_user_id', _getCurrentUserId())
          .order('created_at', ascending: false)
          .limit(limit);

      // Get first emitted value from stream
      final rows = await query.first;

      // Filter by event type in Dart if needed
      final filteredRows = eventType != null
          ? rows.where((row) => row['event_type'] == eventType).toList()
          : rows;

      final events =
          filteredRows.map((row) => CustomEvent.fromRow(row)).toList();

      return Result.success(events);
    } catch (e) {
      return Result.failure(
        DatabaseException.queryFailed('getSentEvents', e),
      );
    }
  }

  /// Mark an event as processed/read by deleting it.
  ///
  /// Once processed, the event will no longer appear in queries or streams.
  Future<Result<void>> markEventProcessed(String eventId) async {
    try {
      await _supabase
          .from('custom_events')
          .delete()
          .eq('id', eventId)
          .eq('to_user_id', _getCurrentUserId()); // Security check

      return const Result.success(null);
    } catch (e) {
      return Result.failure(
        DatabaseException.writeFailed('custom_events', e),
      );
    }
  }

  /// Delete multiple events at once.
  ///
  /// Useful for bulk cleanup operations.
  Future<Result<void>> deleteEvents(List<String> eventIds) async {
    if (eventIds.isEmpty) {
      return const Result.success(null);
    }

    try {
      await _supabase
          .from('custom_events')
          .delete()
          .inFilter('id', eventIds)
          .eq('to_user_id', _getCurrentUserId()); // Security check

      return const Result.success(null);
    } catch (e) {
      return Result.failure(
        DatabaseException.writeFailed('custom_events', e),
      );
    }
  }

  /// Get count of pending events, optionally filtered by type.
  Future<Result<int>> getEventCount({String? eventType}) async {
    try {
      // Stream API only supports single .eq() call
      // Apply eventType filter in Dart instead
      final query = _supabase
          .from('custom_events')
          .stream(primaryKey: ['id']).eq('to_user_id', _getCurrentUserId());

      final rows = await query.first;

      // Filter by event type in Dart if needed
      final count = eventType != null
          ? rows.where((row) => row['event_type'] == eventType).length
          : rows.length;

      return Result.success(count);
    } catch (e) {
      return Result.failure(
        DatabaseException.queryFailed('getEventCount', e),
      );
    }
  }
}
