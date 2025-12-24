import 'dart:convert';

/// Custom event for application-level notifications (friend requests, etc.)
///
/// The SDK provides the infrastructure to send and receive custom events,
/// but does not implement any specific event logic. Applications should
/// implement their own business logic for handling events.
class CustomEvent {
  /// Unique event ID.
  final String id;

  /// Type of event (e.g., 'friend_request', 'game_invite', etc.)
  /// Applications define their own event types.
  final String eventType;

  /// User ID who sent the event.
  final String fromUserId;

  /// User ID who receives the event.
  final String toUserId;

  /// Custom payload data for the event.
  /// Applications can store any JSON-serializable data here.
  final Map<String, dynamic> payload;

  /// When the event was created.
  final DateTime createdAt;

  const CustomEvent({
    required this.id,
    required this.eventType,
    required this.fromUserId,
    required this.toUserId,
    required this.payload,
    required this.createdAt,
  });

  /// Creates a CustomEvent from a database row.
  factory CustomEvent.fromRow(Map<String, dynamic> row) {
    return CustomEvent(
      id: row['id'] as String,
      eventType: row['event_type'] as String,
      fromUserId: row['from_user_id'] as String,
      toUserId: row['to_user_id'] as String,
      payload: _parsePayload(row['payload']),
      createdAt: _parseDateTime(row['created_at']) ?? DateTime.now(),
    );
  }

  /// Converts CustomEvent to a database row.
  Map<String, dynamic> toRow() {
    return {
      'id': id,
      'event_type': eventType,
      'from_user_id': fromUserId,
      'to_user_id': toUserId,
      'payload': jsonEncode(payload),
      'created_at': createdAt.toUtc().toIso8601String(),
    };
  }

  static Map<String, dynamic> _parsePayload(dynamic value) {
    if (value == null) return {};
    if (value is Map<String, dynamic>) return value;
    if (value is String) {
      try {
        return jsonDecode(value) as Map<String, dynamic>;
      } catch (_) {
        return {};
      }
    }
    return {};
  }

  static DateTime? _parseDateTime(dynamic value) {
    if (value == null) return null;
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value);
    return null;
  }

  CustomEvent copyWith({
    String? id,
    String? eventType,
    String? fromUserId,
    String? toUserId,
    Map<String, dynamic>? payload,
    DateTime? createdAt,
  }) {
    return CustomEvent(
      id: id ?? this.id,
      eventType: eventType ?? this.eventType,
      fromUserId: fromUserId ?? this.fromUserId,
      toUserId: toUserId ?? this.toUserId,
      payload: payload ?? this.payload,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CustomEvent &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() =>
      'CustomEvent(id: $id, eventType: $eventType, from: $fromUserId, to: $toUserId)';
}
