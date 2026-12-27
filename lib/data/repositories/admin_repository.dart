import '../../core/network/api_client.dart';
import '../models/company_model.dart';
import '../models/job_model.dart';
import '../models/json_parsers.dart';
import '../models/user_model.dart';

Map<String, dynamic> _asMap(Object? value) {
  return value is Map ? Map<String, dynamic>.from(value) : {};
}

class AdminPage<T> {
  const AdminPage({
    required this.items,
    required this.currentPage,
    required this.lastPage,
  });

  final List<T> items;
  final int currentPage;
  final int lastPage;

  bool get hasMore => currentPage < lastPage;
}

class AdminDashboardStats {
  const AdminDashboardStats({
    required this.totalUsers,
    required this.jobSeekers,
    required this.employers,
    required this.suspendedUsers,
    required this.companies,
    required this.verifiedCompanies,
    required this.totalJobs,
    required this.draftJobs,
    required this.publishedJobs,
    this.scheduledJobs = 0,
    this.expiredJobs = 0,
    required this.closedJobs,
    required this.rejectedJobs,
    required this.applications,
    required this.pendingApplications,
    required this.openReports,
  });

  final int totalUsers;
  final int jobSeekers;
  final int employers;
  final int suspendedUsers;
  final int companies;
  final int verifiedCompanies;
  final int totalJobs;
  final int draftJobs;
  final int publishedJobs;
  final int scheduledJobs;
  final int expiredJobs;
  final int closedJobs;
  final int rejectedJobs;
  final int applications;
  final int pendingApplications;
  final int openReports;

  factory AdminDashboardStats.fromJson(Map<String, dynamic> json) {
    return AdminDashboardStats(
      totalUsers: JsonParsers.parseInt(json['total_users']),
      jobSeekers: JsonParsers.parseInt(json['job_seekers']),
      employers: JsonParsers.parseInt(json['employers']),
      suspendedUsers: JsonParsers.parseInt(json['suspended_users']),
      companies: JsonParsers.parseInt(json['companies']),
      verifiedCompanies: JsonParsers.parseInt(json['verified_companies']),
      totalJobs: JsonParsers.parseInt(json['total_jobs']),
      draftJobs: JsonParsers.parseInt(json['draft_jobs']),
      publishedJobs: JsonParsers.parseInt(json['published_jobs']),
      scheduledJobs: JsonParsers.parseInt(json['scheduled_jobs']),
      expiredJobs: JsonParsers.parseInt(json['expired_jobs']),
      closedJobs: JsonParsers.parseInt(json['closed_jobs']),
      rejectedJobs: JsonParsers.parseInt(json['rejected_jobs']),
      applications: JsonParsers.parseInt(json['applications']),
      pendingApplications: JsonParsers.parseInt(json['pending_applications']),
      openReports: JsonParsers.parseInt(json['open_reports']),
    );
  }
}

class AdminUserRecord {
  const AdminUserRecord({
    required this.user,
    this.location,
    this.companyName,
    this.companyVerified = false,
  });

  final UserModel user;
  final String? location;
  final String? companyName;
  final bool companyVerified;

  factory AdminUserRecord.fromJson(Map<String, dynamic> json) {
    final seeker = _asMap(json['seeker_profile']);
    final company = _asMap(json['company']);
    return AdminUserRecord(
      user: UserModel.fromJson(json),
      location: seeker['location']?.toString(),
      companyName: company['name']?.toString(),
      companyVerified: JsonParsers.parseBool(company['is_verified']),
    );
  }
}

class AdminUserDetail {
  const AdminUserDetail({
    required this.user,
    required this.profile,
    required this.company,
    this.createdAt,
    this.lastActiveAt,
    this.emailVerifiedAt,
  });
  final UserModel user;
  final Map<String, dynamic> profile;
  final Map<String, dynamic> company;
  final String? createdAt;
  final String? lastActiveAt;
  final String? emailVerifiedAt;

  factory AdminUserDetail.fromJson(Map<String, dynamic> json) =>
      AdminUserDetail(
        user: UserModel.fromJson(json),
        profile: _asMap(json['seeker_profile']),
        company: _asMap(json['company']),
        createdAt: json['created_at']?.toString(),
        lastActiveAt: json['last_active_at']?.toString(),
        emailVerifiedAt: json['email_verified_at']?.toString(),
      );
}

class AdminCompanyRecord {
  const AdminCompanyRecord({
    required this.company,
    required this.owner,
    required this.jobsCount,
  });

  final CompanyModel company;
  final UserModel owner;
  final int jobsCount;

  factory AdminCompanyRecord.fromJson(Map<String, dynamic> json) {
    return AdminCompanyRecord(
      company: CompanyModel.fromJson(json),
      owner: UserModel.fromJson(_asMap(json['user'])),
      jobsCount: JsonParsers.parseInt(json['jobs_count']),
    );
  }
}

class AdminReportRecord {
  const AdminReportRecord({
    required this.id,
    required this.reporter,
    required this.reportableType,
    required this.reportableId,
    required this.reason,
    required this.status,
    this.description,
    this.adminNote,
  });

  final int id;
  final UserModel reporter;
  final String reportableType;
  final int reportableId;
  final String reason;
  final String status;
  final String? description;
  final String? adminNote;

  factory AdminReportRecord.fromJson(Map<String, dynamic> json) {
    return AdminReportRecord(
      id: JsonParsers.parseInt(json['id']),
      reporter: UserModel.fromJson(_asMap(json['reporter'])),
      reportableType: (json['reportable_type'] ?? '').toString(),
      reportableId: JsonParsers.parseInt(json['reportable_id']),
      reason: (json['reason'] ?? '').toString(),
      status: (json['status'] ?? 'open').toString(),
      description: json['description']?.toString(),
      adminNote: json['admin_note']?.toString(),
    );
  }
}

class AdminRepository {
  AdminRepository(this._api);

  final ApiClient _api;

  Future<Map<String, dynamic>> fetchFeedback({int page = 1}) =>
      _api.get('/admin/feedback', query: {'page': page});
  Future<void> updateFeedback(int id, String status, String note) async {
    await _api.patch(
      '/admin/feedback/$id',
      body: {'status': status, 'admin_note': note},
    );
  }

  Future<AdminDashboardStats> fetchStats() async {
    final response = await _api.get('/admin/stats');
    final rawStats = response['data'];
    if (rawStats is! Map) {
      throw ApiException(
        message: 'The server returned an invalid admin statistics response.',
      );
    }
    return AdminDashboardStats.fromJson(Map<String, dynamic>.from(rawStats));
  }

  Future<AdminPage<AdminUserRecord>> fetchUsers({
    required String role,
    String query = '',
    String? status,
    int page = 1,
  }) async {
    final response = await _api.get(
      '/admin/users',
      query: {'role': role, 'q': query, 'status': status, 'page': page},
    );
    return _page(response, AdminUserRecord.fromJson);
  }

  Future<AdminUserDetail> fetchUser(int userId) async {
    final response = await _api.get('/admin/users/$userId');
    if (response['data'] is! Map) {
      throw ApiException(
        message: 'The server returned an invalid account profile.',
      );
    }
    return AdminUserDetail.fromJson(_asMap(response['data']));
  }

  Future<void> updateUserStatus(int userId, {required String status}) async {
    await _api.patch('/admin/users/$userId/status', body: {'status': status});
  }

  Future<AdminPage<AdminCompanyRecord>> fetchCompanies({
    String query = '',
    bool? verified,
    int page = 1,
  }) async {
    final response = await _api.get(
      '/admin/companies',
      query: {'q': query, 'is_verified': verified, 'page': page},
    );
    return _page(response, AdminCompanyRecord.fromJson);
  }

  Future<void> updateCompanyVerification(
    int companyId, {
    required bool verified,
  }) async {
    await _api.patch(
      '/admin/companies/$companyId/verify',
      body: {'is_verified': verified},
    );
  }

  Future<List<CategoryModel>> fetchCategories() async {
    final response = await _api.get('/admin/categories');
    return _list(response['data'], CategoryModel.fromJson);
  }

  Future<CategoryModel> createCategory({
    required String name,
    String? icon,
  }) async {
    final response = await _api.post(
      '/admin/categories',
      body: {'name': name, if (icon != null && icon.isNotEmpty) 'icon': icon},
    );
    return CategoryModel.fromJson(_asMap(response['data']));
  }

  Future<CategoryModel> updateCategory(
    int categoryId, {
    required String name,
    bool? isActive,
  }) async {
    final body = <String, dynamic>{'name': name};
    if (isActive != null) {
      body['is_active'] = isActive;
    }
    final response = await _api.put(
      '/admin/categories/$categoryId',
      body: body,
    );
    return CategoryModel.fromJson(_asMap(response['data']));
  }

  Future<void> deleteCategory(int categoryId) async {
    await _api.delete('/admin/categories/$categoryId');
  }

  Future<AdminPage<JobModel>> fetchJobs({
    String query = '',
    String? status,
    int page = 1,
  }) async {
    final response = await _api.get(
      '/admin/jobs',
      query: {'q': query, 'status': status, 'page': page},
    );
    return _page(response, JobModel.fromJson);
  }

  Future<void> moderateJob(
    int jobId, {
    required String status,
    String? note,
  }) async {
    await _api.patch(
      '/admin/jobs/$jobId/moderate',
      body: {
        'status': status,
        if (note != null && note.isNotEmpty) 'moderation_note': note,
      },
    );
  }

  Future<void> deleteJob(int jobId) async {
    await _api.delete('/admin/jobs/$jobId');
  }

  Future<AdminPage<AdminReportRecord>> fetchReports({
    String query = '',
    String? status,
    int page = 1,
  }) async {
    final response = await _api.get(
      '/admin/reports',
      query: {'q': query, 'status': status, 'page': page},
    );
    return _page(response, AdminReportRecord.fromJson);
  }

  Future<void> updateReport(
    int reportId, {
    required String status,
    String? note,
  }) async {
    await _api.patch(
      '/admin/reports/$reportId',
      body: {
        'status': status,
        if (note != null && note.isNotEmpty) 'admin_note': note,
      },
    );
  }

  static AdminPage<T> _page<T>(
    Map<String, dynamic> json,
    T Function(Map<String, dynamic>) parse,
  ) {
    return AdminPage(
      items: _list(json['data'], parse),
      currentPage: JsonParsers.parseInt(json['current_page'], fallback: 1),
      lastPage: JsonParsers.parseInt(json['last_page'], fallback: 1),
    );
  }

  static List<T> _list<T>(
    Object? value,
    T Function(Map<String, dynamic>) parse,
  ) {
    if (value is! List) {
      throw ApiException(
        message: 'The server returned an invalid admin list response.',
      );
    }
    return value.whereType<Map>().map((item) {
      return parse(Map<String, dynamic>.from(item));
    }).toList();
  }
}
