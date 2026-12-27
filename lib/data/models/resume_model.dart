import 'json_parsers.dart';

/// Represents a private CV/resume file record from the `resumes` table.
class ResumeModel {
  const ResumeModel({
    required this.id,
    required this.userId,
    required this.title,
    required this.originalName,
    required this.mimeType,
    required this.fileSize,
    this.isDefault = false,
    this.createdAt,
  });

  final int id;
  final int userId;
  final String title;
  final String originalName;
  final String mimeType;
  final int fileSize;
  final bool isDefault;
  final DateTime? createdAt;

  factory ResumeModel.fromJson(Map<String, dynamic> json) {
    return ResumeModel(
      id: JsonParsers.parseInt(json['id']),
      userId: JsonParsers.parseInt(json['user_id']),
      title: (json['title'] ?? '').toString(),
      originalName: (json['original_name'] ?? json['original_filename'] ?? '')
          .toString(),
      mimeType: (json['mime_type'] ?? 'application/pdf').toString(),
      fileSize: JsonParsers.parseInt(json['file_size']),
      isDefault: JsonParsers.parseBool(json['is_default']),
      createdAt: JsonParsers.parseDate(json['created_at']),
    );
  }

  ResumeModel copyWith({String? title, bool? isDefault}) {
    return ResumeModel(
      id: id,
      userId: userId,
      title: title ?? this.title,
      originalName: originalName,
      mimeType: mimeType,
      fileSize: fileSize,
      isDefault: isDefault ?? this.isDefault,
      createdAt: createdAt,
    );
  }
}
