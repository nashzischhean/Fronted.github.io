import 'job_model.dart';
import 'json_parsers.dart';
import 'resume_model.dart';
import 'user_model.dart';

/// Represents a job application from the `applications` table.
class ApplicationModel {
  const ApplicationModel({
    required this.id,
    required this.jobId,
    required this.userId,
    required this.status,
    this.resumeId,
    this.coverLetter,
    this.employerNotes,
    this.reviewedAt,
    this.createdAt,
    this.job,
    this.resume,
    this.applicant,
    this.applicantProfile,
  });

  final int id;
  final int jobId;
  final int userId;
  final int? resumeId;
  final String? coverLetter;
  final String status;
  final String? employerNotes;
  final DateTime? reviewedAt;
  final DateTime? createdAt;
  final JobModel? job;
  final ResumeModel? resume;
  final UserModel? applicant;
  final JobSeekerProfileModel? applicantProfile;

  bool get canWithdraw =>
      status == 'pending' || status == 'reviewing' || status == 'shortlisted';

  factory ApplicationModel.fromJson(Map<String, dynamic> json) {
    final jobJson = json['job'];
    final resumeJson = json['resume'];
    final user = json['user'];
    final profile = user is Map ? user['seeker_profile'] : null;

    return ApplicationModel(
      id: JsonParsers.parseInt(json['id']),
      jobId: JsonParsers.parseInt(json['job_id']),
      userId: JsonParsers.parseInt(json['user_id']),
      resumeId: JsonParsers.parseNullableInt(json['resume_id']),
      coverLetter: json['cover_letter']?.toString(),
      status: (json['status'] ?? 'pending').toString(),
      employerNotes: (json['employer_notes'] ?? json['employer_note'])
          ?.toString(),
      reviewedAt: JsonParsers.parseDate(json['reviewed_at']),
      createdAt: JsonParsers.parseDate(json['created_at']),
      job: jobJson is Map<String, dynamic> ? JobModel.fromJson(jobJson) : null,
      resume: resumeJson is Map<String, dynamic>
          ? ResumeModel.fromJson(resumeJson)
          : null,
      applicant: user is Map<String, dynamic> ? UserModel.fromJson(user) : null,
      applicantProfile: profile is Map<String, dynamic>
          ? JobSeekerProfileModel.fromJson(profile)
          : null,
    );
  }

  ApplicationModel copyWith({String? status}) {
    return ApplicationModel(
      id: id,
      jobId: jobId,
      userId: userId,
      resumeId: resumeId,
      coverLetter: coverLetter,
      status: status ?? this.status,
      employerNotes: employerNotes,
      reviewedAt: reviewedAt,
      createdAt: createdAt,
      job: job,
      resume: resume,
      applicant: applicant,
      applicantProfile: applicantProfile,
    );
  }
}
