import 'dart:typed_data';

import '../../core/network/api_client.dart';
import '../mock/mock_seed_data.dart';
import '../models/application_model.dart';
import '../models/company_model.dart';
import '../models/job_model.dart';
import '../models/json_parsers.dart';
import '../models/message_model.dart';
import '../models/notification_model.dart';
import '../models/resume_model.dart';
import '../models/user_model.dart';

enum ResetDelivery { email, mailpit }

class AuthResult {
  const AuthResult({required this.user, required this.token, this.profile});

  final UserModel user;
  final String token;
  final JobSeekerProfileModel? profile;
}

class ProfileBundle {
  const ProfileBundle({required this.user, required this.profile});

  final UserModel user;
  final JobSeekerProfileModel profile;
}

class AvatarUploadResult {
  const AvatarUploadResult({required this.user, this.profile});

  final UserModel user;
  final JobSeekerProfileModel? profile;
}

class JobFilterQuery {
  const JobFilterQuery({
    this.keyword = '',
    this.categoryId,
    this.location,
    this.jobType,
    this.experienceLevel,
    this.salaryMin,
    this.salaryMax,
  });

  final String keyword;
  final int? categoryId;
  final String? location;
  final String? jobType;
  final String? experienceLevel;
  final int? salaryMin;
  final int? salaryMax;

  bool get hasActiveFilters =>
      keyword.trim().isNotEmpty ||
      categoryId != null ||
      (location != null && location!.isNotEmpty) ||
      (jobType != null && jobType!.isNotEmpty) ||
      (experienceLevel != null && experienceLevel!.isNotEmpty) ||
      salaryMin != null ||
      salaryMax != null;

  JobFilterQuery copyWith({
    String? keyword,
    int? categoryId,
    bool clearCategory = false,
    String? location,
    bool clearLocation = false,
    String? jobType,
    bool clearJobType = false,
    String? experienceLevel,
    bool clearExperienceLevel = false,
    int? salaryMin,
    bool clearSalaryMin = false,
    int? salaryMax,
    bool clearSalaryMax = false,
  }) {
    return JobFilterQuery(
      keyword: keyword ?? this.keyword,
      categoryId: clearCategory ? null : (categoryId ?? this.categoryId),
      location: clearLocation ? null : (location ?? this.location),
      jobType: clearJobType ? null : (jobType ?? this.jobType),
      experienceLevel: clearExperienceLevel
          ? null
          : (experienceLevel ?? this.experienceLevel),
      salaryMin: clearSalaryMin ? null : (salaryMin ?? this.salaryMin),
      salaryMax: clearSalaryMax ? null : (salaryMax ?? this.salaryMax),
    );
  }
}

/// Repository abstraction implemented by both Live Laravel API and Demo Mode.
abstract class JobConnectRepository {
  Future<AuthResult> login({required String email, required String password});

  Future<ResetDelivery> requestPasswordReset(String email);

  Future<void> resetPassword({
    required String email,
    required String token,
    required String password,
    required String passwordConfirmation,
  });

  Future<AuthResult> register({
    required String name,
    required String email,
    required String password,
    required String passwordConfirmation,
    String role = 'job_seeker',
    String? companyName,
    String? phone,
  });

  Future<void> logout();

  Future<UserModel> fetchCurrentUser();

  Future<ProfileBundle> fetchProfile();

  Future<ProfileBundle> updateProfile({
    required String name,
    String? phone,
    required JobSeekerProfileModel profile,
  });

  Future<AvatarUploadResult> uploadAvatar({
    required String filename,
    String? filePath,
    Uint8List? bytes,
  });

  Future<List<CategoryModel>> fetchCategories();

  Future<List<JobModel>> fetchJobs(JobFilterQuery filter);

  Future<JobModel> fetchJobDetail(int jobId);

  Future<CompanyModel> fetchCompanyDetail(int companyId);

  Future<List<JobModel>> fetchSavedJobs();

  Future<bool> toggleSaveJob(int jobId, {required bool currentlySaved});

  Future<List<ResumeModel>> fetchResumes();

  Future<Uint8List> downloadResume(int resumeId);

  Future<ResumeModel> uploadResume({
    required String title,
    required String filename,
    String? filePath,
    Uint8List? bytes,
    int? fileSize,
    bool isDefault = false,
  });

  Future<ResumeModel> setDefaultResume(int resumeId);

  Future<ResumeModel> renameResume(int resumeId, String title);

  Future<void> deleteResume(int resumeId);

  Future<List<ApplicationModel>> fetchApplications({String? status});

  Future<ApplicationModel> applyForJob({
    required int jobId,
    required int resumeId,
    String? coverLetter,
  });

  Future<ApplicationModel> withdrawApplication(int applicationId);

  Future<List<ConversationModel>> fetchConversations();

  Future<ConversationModel> startApplicantConversation(
    int applicationId,
    UserModel applicant,
  );

  Future<List<MessageModel>> fetchMessages(int peerUserId, {int? jobId});

  Future<MessageModel> sendMessage({
    required int receiverId,
    int? jobId,
    required String body,
  });

  Future<List<NotificationModel>> fetchNotifications();

  Future<void> markNotificationRead(int notificationId);

  Future<void> markAllNotificationsRead();

  Future<void> submitReport({
    required String reportableType,
    required int reportableId,
    required String reason,
    String? details,
  });
}

/// Real REST API repository wired to the Laravel backend contract.
class LiveJobConnectRepository implements JobConnectRepository {
  LiveJobConnectRepository(this._api);

  final ApiClient _api;

  List<T> _parseList<T>(dynamic raw, T Function(Map<String, dynamic>) mapper) {
    if (raw is! List) {
      throw ApiException(
        message: 'The server returned an invalid list response.',
      );
    }
    return raw.whereType<Map<String, dynamic>>().map(mapper).toList();
  }

  Map<String, dynamic> _asMap(dynamic value) {
    if (value is Map<String, dynamic>) return value;
    return const {};
  }

  AuthResult _authResult(Map<String, dynamic> response) {
    final data = _asMap(response['data']);
    final payload = data.isNotEmpty ? data : response;
    final token = (payload['token'] ?? '').toString();
    final userData = _asMap(payload['user']);
    if (token.isEmpty || userData.isEmpty) {
      throw ApiException(
        message: 'The server returned an incomplete sign-in response.',
      );
    }

    final profileData = _asMap(payload['profile']);
    final nestedProfile = _asMap(userData['seeker_profile']);
    final rawProfile = profileData.isNotEmpty ? profileData : nestedProfile;
    _api.setToken(token);

    return AuthResult(
      user: UserModel.fromJson(userData),
      token: token,
      profile: rawProfile.isEmpty
          ? null
          : JobSeekerProfileModel.fromJson(rawProfile),
    );
  }

  @override
  Future<AuthResult> login({
    required String email,
    required String password,
  }) async {
    final res = await _api.post(
      '/auth/login',
      body: {'email': email.trim(), 'password': password},
    );
    return _authResult(res);
  }

  @override
  Future<AuthResult> register({
    required String name,
    required String email,
    required String password,
    required String passwordConfirmation,
    String role = 'job_seeker',
    String? companyName,
    String? phone,
  }) async {
    final res = await _api.post(
      '/auth/register',
      body: {
        'name': name.trim(),
        'email': email.trim(),
        'password': password,
        'password_confirmation': passwordConfirmation,
        'role': role,
        if (companyName != null && companyName.trim().isNotEmpty)
          'company_name': companyName.trim(),
        if (phone != null && phone.trim().isNotEmpty) 'phone': phone.trim(),
      },
    );
    return _authResult(res);
  }

  @override
  Future<ResetDelivery> requestPasswordReset(String email) async {
    final response = await _api.post(
      '/auth/forgot-password',
      body: {'email': email.trim()},
    );
    return response['delivery'] == 'mailpit'
        ? ResetDelivery.mailpit
        : ResetDelivery.email;
  }

  @override
  Future<void> resetPassword({
    required String email,
    required String token,
    required String password,
    required String passwordConfirmation,
  }) async {
    await _api.post(
      '/auth/reset-password',
      body: {
        'email': email.trim(),
        'token': token.trim(),
        'password': password,
        'password_confirmation': passwordConfirmation,
      },
    );
  }

  @override
  Future<void> logout() async {
    try {
      await _api.post('/auth/logout');
    } finally {
      _api.setToken(null);
    }
  }

  @override
  Future<UserModel> fetchCurrentUser() async {
    final response = await _api.get('/auth/me');
    return UserModel.fromJson(_asMap(response['user']));
  }

  @override
  Future<ProfileBundle> fetchProfile() async {
    final res = await _api.get('/seeker/profile');
    final dataMap = _asMap(res['data']);
    final data = dataMap.isNotEmpty ? dataMap : res;
    final user = UserModel.fromJson(_asMap(data['user']));
    final profileMap = _asMap(data['profile']);
    if (profileMap.isEmpty) {
      throw ApiException(
        message: 'The server did not return the job seeker profile.',
      );
    }
    final profile = JobSeekerProfileModel.fromJson(profileMap);
    return ProfileBundle(user: user, profile: profile);
  }

  @override
  Future<ProfileBundle> updateProfile({
    required String name,
    String? phone,
    required JobSeekerProfileModel profile,
  }) async {
    final res = await _api.put(
      '/seeker/profile',
      body: profile.toUpdatePayload(name: name, phone: phone),
    );
    final dataMap = _asMap(res['data']);
    final data = dataMap.isNotEmpty ? dataMap : res;
    final user = UserModel.fromJson(_asMap(data['user']));
    final profileData = _asMap(data['profile']);
    if (profileData.isEmpty) {
      throw ApiException(
        message: 'The server did not return the updated job seeker profile.',
      );
    }
    final updatedProfile = JobSeekerProfileModel.fromJson(profileData);
    return ProfileBundle(user: user, profile: updatedProfile);
  }

  @override
  Future<AvatarUploadResult> uploadAvatar({
    required String filename,
    String? filePath,
    Uint8List? bytes,
  }) async {
    final response = await _api.postMultipart(
      '/profile/avatar',
      fileField: 'avatar',
      filename: filename,
      filePath: filePath,
      bytes: bytes,
    );
    final userData = _asMap(response['user']);
    final profileData = _asMap(response['profile']);
    if (userData.isEmpty) {
      throw ApiException(
        message: 'The server did not return the updated account photo.',
      );
    }
    final user = UserModel.fromJson(userData);
    if (user.avatarUrl == null || user.avatarUrl!.isEmpty) {
      throw ApiException(
        message: 'The server did not return the updated profile photo.',
      );
    }
    return AvatarUploadResult(
      user: user,
      profile: profileData.isEmpty
          ? null
          : JobSeekerProfileModel.fromJson(profileData),
    );
  }

  @override
  Future<List<CategoryModel>> fetchCategories() async {
    final res = await _api.get('/categories');
    return _parseList(res['data'], CategoryModel.fromJson);
  }

  @override
  Future<List<JobModel>> fetchJobs(JobFilterQuery filter) async {
    final res = await _api.get(
      '/jobs',
      query: {
        'q': filter.keyword,
        'category_id': filter.categoryId,
        'location': filter.location,
        'job_type': filter.jobType,
        'experience_level': filter.experienceLevel,
        'salary_min': filter.salaryMin,
        'salary_max': filter.salaryMax,
        'per_page': 30,
      },
    );
    return _parseList(res['data'], JobModel.fromJson);
  }

  @override
  Future<JobModel> fetchJobDetail(int jobId) async {
    final res = await _api.get('/jobs/$jobId');
    return JobModel.fromJson(_asMap(res['data']));
  }

  @override
  Future<CompanyModel> fetchCompanyDetail(int companyId) async {
    final res = await _api.get('/companies/$companyId');
    return CompanyModel.fromJson(_asMap(res['data']));
  }

  @override
  Future<List<JobModel>> fetchSavedJobs() async {
    final res = await _api.get('/saved-jobs');
    return _parseList(res['data'], (savedJob) {
      final job = _asMap(savedJob['job']);
      if (job.isEmpty) {
        throw ApiException(
          message: 'The server returned a saved job without job details.',
        );
      }
      return JobModel.fromJson({...job, 'is_saved': true});
    });
  }

  @override
  Future<bool> toggleSaveJob(int jobId, {required bool currentlySaved}) async {
    if (currentlySaved) {
      await _api.delete('/jobs/$jobId/save');
      return false;
    }
    await _api.post('/jobs/$jobId/save');
    return true;
  }

  @override
  Future<List<ResumeModel>> fetchResumes() async {
    final res = await _api.get('/resumes');
    return _parseList(res['data'], ResumeModel.fromJson);
  }

  @override
  Future<Uint8List> downloadResume(int resumeId) {
    return _api.getBytes('/resumes/$resumeId/download');
  }

  @override
  Future<ResumeModel> uploadResume({
    required String title,
    required String filename,
    String? filePath,
    Uint8List? bytes,
    int? fileSize,
    bool isDefault = false,
  }) async {
    final res = await _api.postMultipart(
      '/resumes',
      fileField: 'file',
      filename: filename,
      filePath: filePath,
      bytes: bytes,
      fields: {'title': title, 'is_default': isDefault ? '1' : '0'},
    );
    return ResumeModel.fromJson(_asMap(res['data']));
  }

  @override
  Future<ResumeModel> setDefaultResume(int resumeId) async {
    final res = await _api.patch('/resumes/$resumeId/default');
    return ResumeModel.fromJson(_asMap(res['data']));
  }

  @override
  Future<ResumeModel> renameResume(int resumeId, String title) async {
    final res = await _api.patch('/resumes/$resumeId', body: {'title': title});
    return ResumeModel.fromJson(_asMap(res['data']));
  }

  @override
  Future<void> deleteResume(int resumeId) async {
    await _api.delete('/resumes/$resumeId');
  }

  @override
  Future<List<ApplicationModel>> fetchApplications({String? status}) async {
    final res = await _api.get('/applications', query: {'status': status});
    return _parseList(res['data'], ApplicationModel.fromJson);
  }

  @override
  Future<ApplicationModel> applyForJob({
    required int jobId,
    required int resumeId,
    String? coverLetter,
  }) async {
    final res = await _api.post(
      '/jobs/$jobId/apply',
      body: {
        'resume_id': resumeId,
        if (coverLetter != null && coverLetter.trim().isNotEmpty)
          'cover_letter': coverLetter.trim(),
      },
    );
    return ApplicationModel.fromJson(_asMap(res['data']));
  }

  @override
  Future<ApplicationModel> withdrawApplication(int applicationId) async {
    final res = await _api.patch('/applications/$applicationId/withdraw');
    return ApplicationModel.fromJson(_asMap(res['data']));
  }

  @override
  Future<List<ConversationModel>> fetchConversations() async {
    final res = await _api.get('/messages/conversations');
    return _parseList(res['data'], ConversationModel.fromJson);
  }

  @override
  Future<ConversationModel> startApplicantConversation(
    int applicationId,
    UserModel applicant,
  ) async {
    final res = await _api.post(
      '/messages/conversations',
      body: {'application_id': applicationId},
    );
    return ConversationModel.fromJson(_asMap(res['data']));
  }

  @override
  Future<List<MessageModel>> fetchMessages(int peerUserId, {int? jobId}) async {
    final res = await _api.get(
      '/messages/$peerUserId',
      query: {'job_id': jobId},
    );
    return _parseList(res['data'], MessageModel.fromJson);
  }

  @override
  Future<MessageModel> sendMessage({
    required int receiverId,
    int? jobId,
    required String body,
  }) async {
    final res = await _api.post(
      '/messages',
      body: {'receiver_id': receiverId, 'job_id': ?jobId, 'body': body.trim()},
    );
    return MessageModel.fromJson(_asMap(res['data']));
  }

  @override
  Future<List<NotificationModel>> fetchNotifications() async {
    final notifications = <NotificationModel>[];
    var page = 1;
    while (true) {
      final res = await _api.get('/notifications', query: {'page': page});
      final paginated = _asMap(res['notifications']);
      notifications.addAll(
        _parseList(paginated['data'], NotificationModel.fromJson),
      );
      final lastPage = int.tryParse('${paginated['last_page']}') ?? 1;
      if (lastPage <= page) break;
      page++;
    }
    return notifications;
  }

  @override
  Future<void> markNotificationRead(int notificationId) async {
    await _api.patch('/notifications/$notificationId/read');
  }

  @override
  Future<void> markAllNotificationsRead() async {
    await _api.patch('/notifications/read-all');
  }

  @override
  Future<void> submitReport({
    required String reportableType,
    required int reportableId,
    required String reason,
    String? details,
  }) async {
    await _api.post(
      '/reports',
      body: {
        'reportable_type': reportableType,
        'reportable_id': reportableId,
        'reason': reason,
        if (details != null && details.trim().isNotEmpty)
          'details': details.trim(),
      },
    );
  }
}

/// In-memory repository for offline UI testing and university demos.
class MockJobConnectRepository implements JobConnectRepository {
  MockJobConnectRepository() {
    _jobs = MockSeedData.buildInitialJobs();
    _resumes = MockSeedData.buildInitialResumes();
    _applications = MockSeedData.buildInitialApplications(_jobs, _resumes);
    _conversations = MockSeedData.buildInitialConversations(_jobs);
    _threads = MockSeedData.buildInitialThreadMessages();
    _notifications = MockSeedData.buildInitialNotifications();
  }

  UserModel _user = MockSeedData.demoUser;
  JobSeekerProfileModel _profile = MockSeedData.demoProfile;
  late List<JobModel> _jobs;
  late List<ResumeModel> _resumes;
  late List<ApplicationModel> _applications;
  late List<ConversationModel> _conversations;
  late Map<int, List<MessageModel>> _threads;
  late List<NotificationModel> _notifications;
  int _nextId = 500;

  @override
  Future<AuthResult> login({
    required String email,
    required String password,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 250));
    if (email.trim().isEmpty || password.trim().length < 6) {
      throw ApiException(
        message: 'Enter a valid email and password (6+ characters).',
        statusCode: 422,
      );
    }
    return AuthResult(
      user: _user,
      token: 'demo-sanctum-token',
      profile: _profile,
    );
  }

  @override
  Future<AuthResult> register({
    required String name,
    required String email,
    required String password,
    required String passwordConfirmation,
    String role = 'job_seeker',
    String? companyName,
    String? phone,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 250));
    if (password != passwordConfirmation) {
      throw ApiException(
        message: 'Password confirmation does not match.',
        statusCode: 422,
      );
    }
    if (role == 'employer') {
      throw ApiException(
        message:
            'Employer accounts require Live API mode. Switch modes in Settings to continue.',
      );
    }
    _user = UserModel(
      id: _user.id,
      name: name.trim(),
      email: email.trim(),
      role: 'job_seeker',
      phone: phone?.trim(),
    );
    return AuthResult(
      user: _user,
      token: 'demo-sanctum-token',
      profile: _profile,
    );
  }

  @override
  Future<ResetDelivery> requestPasswordReset(String email) async {
    throw ApiException(message: 'Switch to Live API to reset your password.');
  }

  @override
  Future<void> resetPassword({
    required String email,
    required String token,
    required String password,
    required String passwordConfirmation,
  }) async {
    throw ApiException(message: 'Switch to Live API to reset your password.');
  }

  @override
  Future<void> logout() async {}

  @override
  Future<UserModel> fetchCurrentUser() async => _user;

  @override
  Future<ProfileBundle> fetchProfile() async {
    return ProfileBundle(user: _user, profile: _profile);
  }

  @override
  Future<ProfileBundle> updateProfile({
    required String name,
    String? phone,
    required JobSeekerProfileModel profile,
  }) async {
    _user = _user.copyWith(name: name.trim(), phone: phone?.trim());
    _profile = profile;
    return ProfileBundle(user: _user, profile: _profile);
  }

  @override
  Future<AvatarUploadResult> uploadAvatar({
    required String filename,
    String? filePath,
    Uint8List? bytes,
  }) async {
    throw ApiException(
      message: 'Profile photo uploads require a live API connection.',
    );
  }

  @override
  Future<List<CategoryModel>> fetchCategories() async {
    return MockSeedData.categories;
  }

  @override
  Future<List<JobModel>> fetchJobs(JobFilterQuery filter) async {
    final kw = filter.keyword.trim().toLowerCase();
    return _jobs.where((job) {
      if (!job.acceptsApplications) return false;
      if (kw.isNotEmpty) {
        final haystack =
            '${job.title} ${job.company?.name ?? ''} ${job.location} ${job.description}'
                .toLowerCase();
        if (!haystack.contains(kw)) return false;
      }
      if (filter.categoryId != null && job.categoryId != filter.categoryId) {
        return false;
      }
      if (filter.location != null &&
          filter.location!.isNotEmpty &&
          job.location.toLowerCase() != filter.location!.toLowerCase()) {
        return false;
      }
      if (filter.jobType != null &&
          filter.jobType!.isNotEmpty &&
          job.jobType != filter.jobType) {
        return false;
      }
      if (filter.experienceLevel != null &&
          filter.experienceLevel!.isNotEmpty &&
          job.experienceLevel != filter.experienceLevel) {
        return false;
      }
      if (filter.salaryMin != null || filter.salaryMax != null) {
        final isOpenSalary =
            job.salaryType == 'negotiable' || job.salaryType == 'competitive';
        if (!isOpenSalary && job.salaryCurrency != 'USD') return false;
        final postedMin = job.salaryMin ?? job.salaryMax;
        final postedMax = job.salaryMax ?? job.salaryMin;
        if (!isOpenSalary &&
            filter.salaryMin != null &&
            (postedMax == null || postedMax < filter.salaryMin!)) {
          return false;
        }
        if (!isOpenSalary &&
            filter.salaryMax != null &&
            (postedMin == null || postedMin > filter.salaryMax!)) {
          return false;
        }
      }
      return true;
    }).toList();
  }

  @override
  Future<JobModel> fetchJobDetail(int jobId) async {
    return _jobs.firstWhere(
      (j) => j.id == jobId,
      orElse: () =>
          throw ApiException(message: 'Job not found', statusCode: 404),
    );
  }

  @override
  Future<CompanyModel> fetchCompanyDetail(int companyId) async {
    return MockSeedData.companies.firstWhere(
      (c) => c.id == companyId,
      orElse: () => MockSeedData.companies.first,
    );
  }

  @override
  Future<List<JobModel>> fetchSavedJobs() async {
    return _jobs.where((job) => job.isSaved).toList();
  }

  @override
  Future<bool> toggleSaveJob(int jobId, {required bool currentlySaved}) async {
    final nextSaved = !currentlySaved;
    _jobs = _jobs
        .map((j) => j.id == jobId ? j.copyWith(isSaved: nextSaved) : j)
        .toList();
    return nextSaved;
  }

  @override
  Future<List<ResumeModel>> fetchResumes() async => List.unmodifiable(_resumes);

  @override
  Future<Uint8List> downloadResume(int resumeId) {
    throw ApiException(message: 'Resume preview is unavailable in demo mode.');
  }

  @override
  Future<ResumeModel> uploadResume({
    required String title,
    required String filename,
    String? filePath,
    Uint8List? bytes,
    int? fileSize,
    bool isDefault = false,
  }) async {
    final newResume = ResumeModel(
      id: ++_nextId,
      userId: _user.id,
      title: title,
      originalName: filename,
      mimeType: filename.toLowerCase().endsWith('.pdf')
          ? 'application/pdf'
          : 'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
      fileSize: fileSize ?? (bytes?.length ?? 250000),
      isDefault: isDefault || _resumes.isEmpty,
      createdAt: DateTime.now(),
    );
    if (newResume.isDefault) {
      _resumes = _resumes.map((r) => r.copyWith(isDefault: false)).toList();
    }
    _resumes = [newResume, ..._resumes];
    return newResume;
  }

  @override
  Future<ResumeModel> setDefaultResume(int resumeId) async {
    ResumeModel? updated;
    _resumes = _resumes.map((r) {
      final next = r.copyWith(isDefault: r.id == resumeId);
      if (r.id == resumeId) updated = next;
      return next;
    }).toList();
    return updated ?? _resumes.first;
  }

  @override
  Future<ResumeModel> renameResume(int resumeId, String title) async {
    ResumeModel? updated;
    _resumes = _resumes.map((resume) {
      final next = resume.id == resumeId
          ? resume.copyWith(title: title)
          : resume;
      if (resume.id == resumeId) updated = next;
      return next;
    }).toList();
    return updated ?? (throw ApiException(message: 'Resume not found.'));
  }

  @override
  Future<void> deleteResume(int resumeId) async {
    final wasDefault = _resumes.any(
      (resume) => resume.id == resumeId && resume.isDefault,
    );
    _resumes = _resumes.where((r) => r.id != resumeId).toList();
    if (wasDefault && _resumes.isNotEmpty) {
      final nextDefault = _resumes.first.id;
      _resumes = _resumes
          .map((resume) => resume.copyWith(isDefault: resume.id == nextDefault))
          .toList();
    }
  }

  @override
  Future<List<ApplicationModel>> fetchApplications({String? status}) async {
    if (status == null || status.isEmpty) {
      return List.unmodifiable(_applications);
    }
    return _applications.where((a) => a.status == status).toList();
  }

  @override
  Future<ApplicationModel> applyForJob({
    required int jobId,
    required int resumeId,
    String? coverLetter,
  }) async {
    if (_applications.any((a) => a.jobId == jobId && a.status != 'withdrawn')) {
      throw ApiException(
        message: 'You have already applied to this job.',
        statusCode: 422,
      );
    }
    final job = await fetchJobDetail(jobId);
    if (!job.acceptsApplications) {
      throw ApiException(
        message: 'This job is not accepting applications.',
        statusCode: 422,
      );
    }
    final resume = _resumes.firstWhere(
      (r) => r.id == resumeId,
      orElse: () => _resumes.first,
    );
    final app = ApplicationModel(
      id: ++_nextId,
      jobId: jobId,
      userId: _user.id,
      resumeId: resume.id,
      coverLetter: coverLetter,
      status: 'pending',
      createdAt: DateTime.now(),
      job: job.copyWith(hasApplied: true, applicationStatus: 'pending'),
      resume: resume,
    );
    _applications = [app, ..._applications];
    _jobs = _jobs
        .map(
          (j) => j.id == jobId
              ? j.copyWith(hasApplied: true, applicationStatus: 'pending')
              : j,
        )
        .toList();
    _notifications = [
      NotificationModel(
        id: ++_nextId,
        userId: _user.id,
        type: 'application_status',
        title: 'Application Submitted',
        body: 'You applied for ${job.title} at ${job.company?.name ?? ''}.',
        data: {'job_id': job.id, 'application_id': app.id},
        createdAt: DateTime.now(),
      ),
      ..._notifications,
    ];
    return app;
  }

  @override
  Future<ApplicationModel> withdrawApplication(int applicationId) async {
    ApplicationModel? result;
    _applications = _applications.map((a) {
      if (a.id == applicationId) {
        result = a.copyWith(status: 'withdrawn');
        return result!;
      }
      return a;
    }).toList();
    if (result != null) {
      _jobs = _jobs
          .map(
            (j) => j.id == result!.jobId
                ? j.copyWith(applicationStatus: 'withdrawn')
                : j,
          )
          .toList();
    }
    return result ??
        (throw ApiException(message: 'Application not found', statusCode: 404));
  }

  @override
  Future<List<ConversationModel>> fetchConversations() async {
    return List.unmodifiable(_conversations);
  }

  @override
  Future<ConversationModel> startApplicantConversation(
    int applicationId,
    UserModel applicant,
  ) async {
    for (final conversation in _conversations) {
      if (conversation.peerUser.id == applicant.id) return conversation;
    }
    final conversation = ConversationModel(peerUser: applicant);
    _conversations = [conversation, ..._conversations];
    return conversation;
  }

  @override
  Future<List<MessageModel>> fetchMessages(int peerUserId, {int? jobId}) async {
    _conversations = _conversations
        .map(
          (c) => c.peerUser.id == peerUserId ? c.copyWith(unreadCount: 0) : c,
        )
        .toList();
    return List.unmodifiable(_threads[peerUserId] ?? const []);
  }

  @override
  Future<MessageModel> sendMessage({
    required int receiverId,
    int? jobId,
    required String body,
  }) async {
    final msg = MessageModel(
      id: JsonParsers.parseInt(++_nextId),
      senderId: _user.id,
      receiverId: receiverId,
      jobId: jobId,
      body: body.trim(),
      createdAt: DateTime.now(),
    );
    final existing = List<MessageModel>.from(_threads[receiverId] ?? const []);
    existing.add(msg);
    _threads[receiverId] = existing;
    _conversations = _conversations.map((c) {
      if (c.peerUser.id == receiverId) {
        return c.copyWith(lastMessage: msg, unreadCount: 0);
      }
      return c;
    }).toList();
    return msg;
  }

  @override
  Future<List<NotificationModel>> fetchNotifications() async {
    return List.unmodifiable(_notifications);
  }

  @override
  Future<void> markNotificationRead(int notificationId) async {
    _notifications = _notifications
        .map(
          (n) =>
              n.id == notificationId ? n.copyWith(readAt: DateTime.now()) : n,
        )
        .toList();
  }

  @override
  Future<void> markAllNotificationsRead() async {
    final now = DateTime.now();
    _notifications = _notifications
        .map((n) => n.copyWith(readAt: n.readAt ?? now))
        .toList();
  }

  @override
  Future<void> submitReport({
    required String reportableType,
    required int reportableId,
    required String reason,
    String? details,
  }) async {
    // Recorded in backend in live mode.
  }
}
