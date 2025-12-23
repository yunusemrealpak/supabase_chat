import 'dart:convert';

/// Channel types supported by the chat system.
enum ChannelType {
  direct,
  group,
  public;

  static ChannelType fromString(String value) {
    return ChannelType.values.firstWhere(
      (e) => e.name == value,
      orElse: () => ChannelType.group,
    );
  }
}

/// Metadata for a channel (name, description, image).
class ChannelMetadata {
  final String? name;
  final String? description;
  final String? imageUrl;

  const ChannelMetadata({this.name, this.description, this.imageUrl});

  factory ChannelMetadata.fromJson(String? json) {
    if (json == null || json.isEmpty) {
      return const ChannelMetadata();
    }
    try {
      final map = jsonDecode(json) as Map<String, dynamic>;
      return ChannelMetadata(
        name: map['name'] as String?,
        description: map['description'] as String?,
        imageUrl: map['image_url'] as String?,
      );
    } catch (_) {
      return const ChannelMetadata();
    }
  }

  String toJson() {
    return jsonEncode({
      if (name != null) 'name': name,
      if (description != null) 'description': description,
      if (imageUrl != null) 'image_url': imageUrl,
    });
  }

  bool get isEmpty => name == null && description == null && imageUrl == null;

  ChannelMetadata copyWith({
    String? name,
    String? description,
    String? imageUrl,
  }) {
    return ChannelMetadata(
      name: name ?? this.name,
      description: description ?? this.description,
      imageUrl: imageUrl ?? this.imageUrl,
    );
  }
}

/// Represents a chat channel (room).
class Channel {
  final String id;
  final ChannelType type;
  final String? slug;
  final String? createdBy;
  final ChannelMetadata metadata;
  final DateTime? lastMessageAt;
  final DateTime createdAt;

  const Channel({
    required this.id,
    required this.type,
    this.slug,
    this.createdBy,
    this.metadata = const ChannelMetadata(),
    this.lastMessageAt,
    required this.createdAt,
  });

  /// Creates a Channel from a PowerSync row (Map).
  factory Channel.fromRow(Map<String, dynamic> row) {
    return Channel(
      id: row['id'] as String,
      type: ChannelType.fromString(row['type'] as String? ?? 'group'),
      slug: row['slug'] as String?,
      createdBy: row['created_by'] as String?,
      metadata: ChannelMetadata.fromJson(row['metadata'] as String?),
      lastMessageAt: _parseDateTime(row['last_message_at']),
      createdAt: _parseDateTime(row['created_at']) ?? DateTime.now(),
    );
  }

  /// Converts Channel to a Map for database operations.
  Map<String, dynamic> toRow() {
    return {
      'id': id,
      'type': type.name,
      'slug': slug,
      'created_by': createdBy,
      'metadata': metadata.toJson(),
      'last_message_at': lastMessageAt?.toUtc().toIso8601String(),
      'created_at': createdAt.toUtc().toIso8601String(),
    };
  }

  bool get isDirect => type == ChannelType.direct;
  bool get isGroup => type == ChannelType.group;
  bool get isPublic => type == ChannelType.public;

  /// Returns display name: metadata.name for groups, or null for direct chats.
  /// For direct chats, the UI should show the other user's name.
  String? get displayName => metadata.name;

  Channel copyWith({
    String? id,
    ChannelType? type,
    String? slug,
    String? createdBy,
    ChannelMetadata? metadata,
    DateTime? lastMessageAt,
    DateTime? createdAt,
  }) {
    return Channel(
      id: id ?? this.id,
      type: type ?? this.type,
      slug: slug ?? this.slug,
      createdBy: createdBy ?? this.createdBy,
      metadata: metadata ?? this.metadata,
      lastMessageAt: lastMessageAt ?? this.lastMessageAt,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Channel && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'Channel(id: $id, type: ${type.name}, slug: $slug)';
}

DateTime? _parseDateTime(dynamic value) {
  if (value == null) return null;
  if (value is DateTime) return value;
  if (value is String) return DateTime.tryParse(value);
  return null;
}
