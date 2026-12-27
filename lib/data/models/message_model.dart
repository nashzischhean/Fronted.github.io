import 'job_model.dart';
import 'json_parsers.dart';
import 'user_model.dart';

/// Represents a chat message from the `messages` table.
class MessageModel {
  const MessageModel({
    required this.id,
    required this.senderId,
    required this.receiverId,
    required this.body,
    this.jobId,
    this.readAt,
    this.createdAt,
  });

  final int id;
  final int senderId;
  final int receiverId;
  final int? jobId;
  final String body;
  final DateTime? readAt;
  final DateTime? createdAt;

  factory MessageModel.fromJson(Map<String, dynamic> json) {
    return MessageModel(
      id: JsonParsers.parseInt(json['id']),
      senderId: JsonParsers.parseInt(json['sender_id']),
      receiverId: JsonParsers.parseInt(json['receiver_id']),
      jobId: JsonParsers.parseNullableInt(json['job_id']),
      body: (json['body'] ?? '').toString(),
      readAt: JsonParsers.parseDate(json['read_at']),
      createdAt: JsonParsers.parseDate(json['created_at']),
    );
  }
}

/// Summary row for the conversations inbox.
class ConversationModel {
  const ConversationModel({
    required this.peerUser,
    this.job,
    this.lastMessage,
    this.unreadCount = 0,
  });

  final UserModel peerUser;
  final JobModel? job;
  final MessageModel? lastMessage;
  final int unreadCount;

  factory ConversationModel.fromJson(Map<String, dynamic> json) {
    final peerJson = json['peer_user'] ?? json['user'];
    final jobJson = json['job'];
    final lastMsgJson = json['last_message'];

    return ConversationModel(
      peerUser: peerJson is Map<String, dynamic>
          ? UserModel.fromJson(peerJson)
          : const UserModel(
              id: 0,
              name: 'Recruiter',
              email: '',
              role: 'employer',
            ),
      job: jobJson is Map<String, dynamic> ? JobModel.fromJson(jobJson) : null,
      lastMessage: lastMsgJson is Map<String, dynamic>
          ? MessageModel.fromJson(lastMsgJson)
          : null,
      unreadCount: JsonParsers.parseInt(json['unread_count']),
    );
  }

  ConversationModel copyWith({MessageModel? lastMessage, int? unreadCount}) {
    return ConversationModel(
      peerUser: peerUser,
      job: job,
      lastMessage: lastMessage ?? this.lastMessage,
      unreadCount: unreadCount ?? this.unreadCount,
    );
  }
}
