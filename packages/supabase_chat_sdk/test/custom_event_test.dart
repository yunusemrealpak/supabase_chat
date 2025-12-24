import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_chat_sdk/src/models/custom_event.dart';

void main() {
  group('CustomEvent Model Tests', () {
    test('should create CustomEvent from row data', () {
      final row = {
        'id': '123e4567-e89b-12d3-a456-426614174000',
        'event_type': 'friend_request',
        'from_user_id': 'user-1',
        'to_user_id': 'user-2',
        'payload': {'message': 'Let\'s be friends!'},
        'created_at': '2024-01-15T10:30:00Z',
      };

      final event = CustomEvent.fromRow(row);

      expect(event.id, equals('123e4567-e89b-12d3-a456-426614174000'));
      expect(event.eventType, equals('friend_request'));
      expect(event.fromUserId, equals('user-1'));
      expect(event.toUserId, equals('user-2'));
      expect(event.payload['message'], equals('Let\'s be friends!'));
      expect(event.createdAt.year, equals(2024));
    });

    test('should handle null payload gracefully', () {
      final row = {
        'id': '123e4567-e89b-12d3-a456-426614174000',
        'event_type': 'simple_event',
        'from_user_id': 'user-1',
        'to_user_id': 'user-2',
        'payload': null,
        'created_at': '2024-01-15T10:30:00Z',
      };

      final event = CustomEvent.fromRow(row);

      expect(event.payload, equals({}));
    });

    test('should convert CustomEvent to row format', () {
      final event = CustomEvent(
        id: '123e4567-e89b-12d3-a456-426614174000',
        eventType: 'game_invite',
        fromUserId: 'user-1',
        toUserId: 'user-2',
        payload: {'game': 'chess', 'room': '42'},
        createdAt: DateTime.utc(2024, 1, 15, 10, 30),
      );

      final row = event.toRow();

      expect(row['id'], equals('123e4567-e89b-12d3-a456-426614174000'));
      expect(row['event_type'], equals('game_invite'));
      expect(row['from_user_id'], equals('user-1'));
      expect(row['to_user_id'], equals('user-2'));
      expect(row['created_at'], equals('2024-01-15T10:30:00.000Z'));
    });

    test('should support copyWith for event modifications', () {
      final original = CustomEvent(
        id: '123e4567-e89b-12d3-a456-426614174000',
        eventType: 'friend_request',
        fromUserId: 'user-1',
        toUserId: 'user-2',
        payload: {'message': 'Hello'},
        createdAt: DateTime.utc(2024, 1, 15),
      );

      final modified = original.copyWith(
        payload: {'message': 'Updated message'},
      );

      expect(modified.id, equals(original.id));
      expect(modified.eventType, equals(original.eventType));
      expect(modified.payload['message'], equals('Updated message'));
      expect(original.payload['message'], equals('Hello'));
    });

    test('should implement equality based on id', () {
      final event1 = CustomEvent(
        id: 'same-id',
        eventType: 'event1',
        fromUserId: 'user-1',
        toUserId: 'user-2',
        payload: {},
        createdAt: DateTime.now(),
      );

      final event2 = CustomEvent(
        id: 'same-id',
        eventType: 'event2',
        fromUserId: 'user-3',
        toUserId: 'user-4',
        payload: {'different': 'data'},
        createdAt: DateTime.now(),
      );

      final event3 = CustomEvent(
        id: 'different-id',
        eventType: 'event1',
        fromUserId: 'user-1',
        toUserId: 'user-2',
        payload: {},
        createdAt: DateTime.now(),
      );

      expect(event1, equals(event2)); // Same ID
      expect(event1, isNot(equals(event3))); // Different ID
      expect(event1.hashCode, equals(event2.hashCode));
    });

    test('should parse JSON string payload correctly', () {
      final row = {
        'id': '123e4567-e89b-12d3-a456-426614174000',
        'event_type': 'notification',
        'from_user_id': 'user-1',
        'to_user_id': 'user-2',
        'payload': '{"title":"Test","count":5}',
        'created_at': '2024-01-15T10:30:00Z',
      };

      final event = CustomEvent.fromRow(row);

      expect(event.payload['title'], equals('Test'));
      expect(event.payload['count'], equals(5));
    });

    test('should handle invalid JSON in payload gracefully', () {
      final row = {
        'id': '123e4567-e89b-12d3-a456-426614174000',
        'event_type': 'notification',
        'from_user_id': 'user-1',
        'to_user_id': 'user-2',
        'payload': 'invalid-json{',
        'created_at': '2024-01-15T10:30:00Z',
      };

      final event = CustomEvent.fromRow(row);

      expect(event.payload, equals({}));
    });

    test('should provide meaningful toString output', () {
      final event = CustomEvent(
        id: 'test-id',
        eventType: 'friend_request',
        fromUserId: 'user-1',
        toUserId: 'user-2',
        payload: {},
        createdAt: DateTime.now(),
      );

      final str = event.toString();

      expect(str, contains('test-id'));
      expect(str, contains('friend_request'));
      expect(str, contains('user-1'));
      expect(str, contains('user-2'));
    });
  });
}
