import '../../core/utils/job_calendar.dart';
import 'company_model.dart';
import 'json_parsers.dart';

/// Represents a job vacancy from the `jobs` table.
class JobModel {
  const JobModel({
    required this.id,
    required this.title,
    required this.slug,
    required this.description,
    required this.location,
    required this.jobType,
    required this.experienceLevel,
    this.shareUrl,
    this.companyId,
    this.categoryId,
    this.requirements,
    this.responsibilities,
    this.salaryMin,
    this.salaryMax,
    this.salaryType,
    this.salaryCurrency = 'USD',
    this.isSalaryNegotiable = false,
    this.vacanciesCount = 1,
    this.applicationsCount = 0,
    this.postingDate,
    this.deadline,
    this.status = 'published',
    this.viewsCount = 0,
    this.isSaved = false,
    this.hasApplied = false,
    this.applicationStatus,
    this.createdAt,
    this.company,
    this.category,
  });

  final int id;
  final String? shareUrl;
  final int? companyId;
  final int? categoryId;
  final String title;
  final String slug;
  final String description;
  final String? requirements;
  final String? responsibilities;
  final String location;
  final String jobType;
  final String experienceLevel;
  final int? salaryMin;
  final int? salaryMax;
  final String? salaryType;
  final String salaryCurrency;
  final bool isSalaryNegotiable;
  final int vacanciesCount;
  final int applicationsCount;
  final DateTime? postingDate;
  final DateTime? deadline;
  final String status;
  final int viewsCount;
  final bool isSaved;
  final bool hasApplied;
  final String? applicationStatus;
  final DateTime? createdAt;
  final CompanyModel? company;
  final CategoryModel? category;

  DateTime? get postedOn =>
      postingDate ?? (createdAt == null ? null : JobCalendar.day(createdAt!));

  // Recheck cached listings when the calendar day changes while the app is open.
  String get listingStatus => statusOn(JobCalendar.day());

  String statusOn(DateTime today) {
    if (status != 'published' && status != 'scheduled') return status;
    if (deadline != null && deadline!.isBefore(today)) return 'expired';
    if (postingDate != null) {
      return postingDate!.isAfter(today) ? 'scheduled' : 'published';
    }
    return status;
  }

  bool get acceptsApplications => listingStatus == 'published';

  factory JobModel.fromJson(Map<String, dynamic> json) {
    final companyJson = json['company'];
    final categoryJson = json['category'];
    final salaryMin = JsonParsers.parseNullableInt(json['salary_min']);
    final salaryMax = JsonParsers.parseNullableInt(json['salary_max']);
    final isSalaryNegotiable = JsonParsers.parseBool(
      json['is_salary_negotiable'],
    );
    final rawSalaryType = json['salary_type']?.toString();
    final salaryType = rawSalaryType == null || rawSalaryType.isEmpty
        ? isSalaryNegotiable
              ? 'negotiable'
              : salaryMin == null && salaryMax == null
              ? null
              : salaryMin == salaryMax
              ? 'fixed'
              : 'range'
        : rawSalaryType;

    return JobModel(
      id: JsonParsers.parseInt(json['id']),
      shareUrl: json['share_url']?.toString(),
      companyId: JsonParsers.parseNullableInt(json['company_id']),
      categoryId: JsonParsers.parseNullableInt(json['category_id']),
      title: (json['title'] ?? '').toString(),
      slug: (json['slug'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      requirements: json['requirements']?.toString(),
      responsibilities: json['responsibilities']?.toString(),
      location: (json['location'] ?? 'Phnom Penh').toString(),
      jobType: (json['job_type'] ?? 'full_time').toString(),
      experienceLevel: (json['experience_level'] ?? 'junior').toString(),
      salaryMin: salaryMin,
      salaryMax: salaryMax,
      salaryType: salaryType,
      salaryCurrency: (json['salary_currency'] ?? json['currency'] ?? 'USD')
          .toString(),
      isSalaryNegotiable: isSalaryNegotiable || salaryType == 'negotiable',
      vacanciesCount: JsonParsers.parseInt(
        json['vacancies_count'],
        fallback: 1,
      ),
      applicationsCount: JsonParsers.parseInt(json['applications_count']),
      postingDate: JsonParsers.parseDate(json['posting_date']),
      deadline: JsonParsers.parseDate(json['deadline']),
      status: (json['status'] ?? 'published').toString(),
      viewsCount: JsonParsers.parseInt(json['views_count']),
      isSaved: JsonParsers.parseBool(json['is_saved']),
      hasApplied: JsonParsers.parseBool(json['has_applied']),
      applicationStatus: json['application_status']?.toString(),
      createdAt: JsonParsers.parseDate(json['created_at']),
      company: companyJson is Map<String, dynamic>
          ? CompanyModel.fromJson(companyJson)
          : null,
      category: categoryJson is Map<String, dynamic>
          ? CategoryModel.fromJson(categoryJson)
          : null,
    );
  }

  JobModel copyWith({
    bool? isSaved,
    bool? hasApplied,
    String? applicationStatus,
  }) {
    return JobModel(
      id: id,
      shareUrl: shareUrl,
      companyId: companyId,
      categoryId: categoryId,
      title: title,
      slug: slug,
      description: description,
      requirements: requirements,
      responsibilities: responsibilities,
      location: location,
      jobType: jobType,
      experienceLevel: experienceLevel,
      salaryMin: salaryMin,
      salaryMax: salaryMax,
      salaryType: salaryType,
      salaryCurrency: salaryCurrency,
      isSalaryNegotiable: isSalaryNegotiable,
      vacanciesCount: vacanciesCount,
      applicationsCount: applicationsCount,
      postingDate: postingDate,
      deadline: deadline,
      status: status,
      viewsCount: viewsCount,
      isSaved: isSaved ?? this.isSaved,
      hasApplied: hasApplied ?? this.hasApplied,
      applicationStatus: applicationStatus ?? this.applicationStatus,
      createdAt: createdAt,
      company: company,
      category: category,
    );
  }
}
