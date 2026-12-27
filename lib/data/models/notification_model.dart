import 'json_parsers.dart';

/// Represents an alert from the `notifications` table.
class NotificationModel {
  const NotificationModel({
    required this.id,
    required this.userId,
    required this.type,
    required this.title,
    required this.body,
    this.data,
    this.readAt,
    this.createdAt,
  });

  final int id;
  final int userId;
  final String type;
  final String title;
  final String body;
  final Map<String, dynamic>? data;
  final DateTime? readAt;
  final DateTime? createdAt;

  bool get isRead => readAt != null;

  factory NotificationModel.fromJson(Map<String, dynamic> json) {
    final rawData = json['data'];
    return NotificationModel(
      id: JsonParsers.parseInt(json['id']),
      userId: JsonParsers.parseInt(json['user_id']),
      type: (json['type'] ?? 'general').toString(),
      title: (json['title'] ?? '').toString(),
      body: (json['body'] ?? '').toString(),
      data: rawData is Map<String, dynamic> ? rawData : null,
      readAt: JsonParsers.parseDate(json['read_at']),
      createdAt: JsonParsers.parseDate(json['created_at']),
    );
  }

  NotificationModel copyWith({DateTime? readAt}) {
    return NotificationModel(
      id: id,
      userId: userId,
      type: type,
      title: title,
      body: body,
      data: data,
      readAt: readAt ?? this.readAt,
      createdAt: createdAt,
    );
  }
}
