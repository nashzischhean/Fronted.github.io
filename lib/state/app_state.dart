import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/app_localizations.dart';
import '../core/config/api_config.dart';
import '../core/network/api_client.dart';
import '../data/models/application_model.dart';
import '../data/models/company_model.dart';
import '../data/models/job_model.dart';
import '../data/models/message_model.dart';
import '../data/models/notification_model.dart';
import '../data/models/resume_model.dart';
import '../data/models/user_model.dart';
import '../data/repositories/admin_repository.dart';
import '../data/repositories/employer_repository.dart';
import '../data/repositories/job_connect_repository.dart';
import '../data/repositories/talent_repository.dart';

/// Central application state shared across all Job Seeker screens.
class AppState extends ChangeNotifier {
  AppState({
    ApiClient? apiClient,
    JobConnectRepository? overrideRepository,
    bool initialDemoMode = false,
  }) : _apiClient = apiClient ?? ApiClient(baseUrl: ApiConfig.defaultBaseUrl),
       _isDemoMode = initialDemoMode,
       _overrideRepository = overrideRepository {
    _repository = _buildRepository();
  }

  static const _kTokenKey = 'jc_auth_token';
  static const _kBaseUrlKey = 'jc_base_url';
  static const _kDemoModeKey = 'jc_demo_mode';
  static const _kLanguageKey = 'jc_language';
  static const _kThemeKey = 'jc_theme';

  final ApiClient _apiClient;
  final JobConnectRepository? _overrideRepository;
  late final AdminRepository adminRepository = AdminRepository(_apiClient);
  late final EmployerRepository employerRepository = EmployerRepository(
    _apiClient,
  );
  late final TalentRepository talentRepository = TalentRepository(_apiClient);
  late JobConnectRepository _repository;

  bool _isDemoMode;
  String _languageCode = 'en';
  ThemeMode _themeMode = ThemeMode.light;
  bool _isInitializing = true;
  bool _isGuest = false;
  bool _isLoadingJobs = false;
  bool _isBusy = false;

  UserModel? _currentUser;
  JobSeekerProfileModel? _profile;
  List<CategoryModel> _categories = const [];
  List<JobModel> _jobs = const [];
  List<JobModel> _savedJobs = const [];
  List<ResumeModel> _resumes = const [];
  List<ApplicationModel> _applications = const [];
  List<ConversationModel> _conversations = const [];
  final Map<int, List<MessageModel>> _messageCache = {};
  final Map<int, int> _messageRevisions = {};
  List<NotificationModel> _notifications = const [];
  JobFilterQuery _filter = const JobFilterQuery();
  Timer? _messageUpdatesTimer;
  bool _refreshingMessageUpdates = false;
  int _notificationRevision = 0;

  void startMessageUpdates() {
    _messageUpdatesTimer?.cancel();
    _messageUpdatesTimer = Timer.periodic(const Duration(seconds: 15), (
      _,
    ) async {
      if (_currentUser == null || _refreshingMessageUpdates) return;
      final userId = _currentUser!.id;
      _refreshingMessageUpdates = true;
      try {
        final revision = _notificationRevision;
        final results = await Future.wait([
          _repository
              .fetchConversations()
              .then<List<ConversationModel>?>((value) => value)
              .catchError((_) => null),
          _repository
              .fetchNotifications()
              .then<List<NotificationModel>?>((value) => value)
              .catchError((_) => null),
        ]);
        if (_currentUser?.id != userId) return;
        if (results[0] != null) {
          _conversations = results[0] as List<ConversationModel>;
        }
        if (results[1] != null && revision == _notificationRevision) {
          _notifications = results[1] as List<NotificationModel>;
        }
        notifyListeners();
      } catch (_) {
        // Retry when the next update is due.
      } finally {
        _refreshingMessageUpdates = false;
      }
    });
  }

  @override
  void dispose() {
    _messageUpdatesTimer?.cancel();
    _currentUser = null;
    super.dispose();
  }

  bool get isDemoMode => _isDemoMode;
  String get languageCode => _languageCode;
  ThemeMode get themeMode => _themeMode;
  String get baseUrl => _apiClient.baseUrl;
  bool get isInitializing => _isInitializing;
  bool get isAuthenticated => _currentUser != null;
  bool get isGuest => _isGuest && !isAuthenticated;

  void browseAsGuest() {
    _isGuest = true;
    notifyListeners();
  }

  bool get isLoadingJobs => _isLoadingJobs;
  bool get isBusy => _isBusy;
  UserModel? get currentUser => _currentUser;
  JobSeekerProfileModel? get profile => _profile;
  List<CategoryModel> get categories => _categories;
  List<JobModel> get jobs => _jobs;
  List<JobModel> get savedJobs => _savedJobs;
  List<ResumeModel> get resumes => _resumes;
  List<ApplicationModel> get applications => _applications;
  List<ConversationModel> get conversations => _conversations;
  List<NotificationModel> get notifications => _notifications;
  JobFilterQuery get filter => _filter;

  int get unreadNotificationsCount =>
      _notifications.where((n) => !n.isRead).length;

  int get unreadMessagesCount =>
      _conversations.fold(0, (sum, c) => sum + c.unreadCount);

  JobConnectRepository _buildRepository() {
    if (_overrideRepository != null) return _overrideRepository;
    return _isDemoMode
        ? MockJobConnectRepository()
        : LiveJobConnectRepository(_apiClient);
  }

  /// Restores persisted API settings and active session if available.
  Future<void> initialize() async {
    _isInitializing = true;
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      _languageCode = prefs.getString(_kLanguageKey) == 'km' ? 'km' : 'en';
      _themeMode =
          ThemeMode.values
              .where((mode) => mode.name == prefs.getString(_kThemeKey))
              .firstOrNull ??
          ThemeMode.system;
      AppLocalizations.language.value = _languageCode;
      final savedUrl = prefs.getString(_kBaseUrlKey);
      if (savedUrl != null && savedUrl.isNotEmpty) {
        _apiClient.setBaseUrl(savedUrl);
      }

      if (_overrideRepository == null) {
        // Older installs may have selected the retired offline demo mode.
        _isDemoMode = false;
        await prefs.setBool(_kDemoModeKey, false);
        _repository = _buildRepository();
      }

      final savedToken = prefs.getString(_kTokenKey);
      if (!_isDemoMode && savedToken != null && savedToken.isNotEmpty) {
        _apiClient.setToken(savedToken);
        final currentUser = await _repository.fetchCurrentUser();
        _currentUser = currentUser;
        if (currentUser.role == 'admin' || currentUser.role == 'employer') {
          _profile = null;
          if (currentUser.role == 'employer') {
            try {
              await refreshAllData();
            } catch (_) {
              // Preserve employer sessions when a secondary feed is offline.
            }
          }
        } else {
          final bundle = await _repository.fetchProfile();
          _currentUser = bundle.user.copyWith(
            avatarUrl: bundle.profile.avatarUrl,
          );
          _profile = bundle.profile;
          // A valid session must survive a failure in an optional data feed.
          // Previously, one unavailable endpoint (for example notifications)
          // fell into the outer auth handler and cleared a valid token.
          try {
            await refreshAllData();
          } catch (_) {
            // Keep the authenticated shell available; screens can retry their
            // own data through pull-to-refresh or their explicit actions.
          }
        }
      }
    } catch (_) {
      // Token expired or backend offline -> fall back cleanly to login screen
      _apiClient.setToken(null);
      _currentUser = null;
      _profile = null;
    } finally {
      _isInitializing = false;
      notifyListeners();
    }
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kThemeKey, mode.name);
  }

  Future<void> submitFeedback(String category, String message) async {
    if (_isDemoMode) {
      throw ApiException(message: 'Feedback requires a live connection.');
    }
    await _apiClient.post(
      '/feedback',
      body: {'category': category, 'message': message},
    );
  }

  /// Changes the interface language and remembers the user's preference.
  Future<void> setLanguage(String languageCode) async {
    final normalized = languageCode == 'km' ? 'km' : 'en';
    if (_languageCode == normalized) return;
    _languageCode = normalized;
    AppLocalizations.language.value = normalized;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kLanguageKey, normalized);
  }

  /// Switches between Live Laravel API mode and Offline Demo mode.
  Future<void> updateConnectionSettings({
    required bool demoMode,
    required String baseUrl,
  }) async {
    final normalized = baseUrl.trim();
    if (normalized.isNotEmpty) {
      _apiClient.setBaseUrl(normalized);
    }

    final modeChanged = _isDemoMode != demoMode;
    _isDemoMode = demoMode;
    if (_overrideRepository == null) {
      _repository = _buildRepository();
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kDemoModeKey, _isDemoMode);
    await prefs.setString(_kBaseUrlKey, _apiClient.baseUrl);

    if (modeChanged && _currentUser != null) {
      await prefs.remove(_kTokenKey);
      _apiClient.setToken(null);
      _clearSessionData();
    }
    notifyListeners();
  }

  Future<void> login({required String email, required String password}) async {
    _isBusy = true;
    notifyListeners();
    try {
      final result = await _repository.login(email: email, password: password);
      await _applyAuthResult(result);
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  Future<ResetDelivery> requestPasswordReset(String email) =>
      _repository.requestPasswordReset(email);

  Future<void> resetPassword({
    required String email,
    required String token,
    required String password,
    required String passwordConfirmation,
  }) => _repository.resetPassword(
    email: email,
    token: token,
    password: password,
    passwordConfirmation: passwordConfirmation,
  );

  Future<void> register({
    required String name,
    required String email,
    required String password,
    required String passwordConfirmation,
    String role = 'job_seeker',
    String? companyName,
    String? phone,
  }) async {
    _isBusy = true;
    notifyListeners();
    try {
      final result = await _repository.register(
        name: name,
        email: email,
        password: password,
        passwordConfirmation: passwordConfirmation,
        role: role,
        companyName: companyName,
        phone: phone,
      );
      await _applyAuthResult(result);
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  Future<void> _applyAuthResult(AuthResult result) async {
    _currentUser = result.user.copyWith(avatarUrl: result.profile?.avatarUrl);
    _profile = result.profile;
    _isGuest = false;
    if (!_isDemoMode) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kTokenKey, result.token);
    }
    if (result.user.role != 'admin') {
      try {
        await refreshAllData();
      } catch (_) {
        // Authentication succeeded even if an optional feed is unavailable.
      }
    }
  }

  Future<void> logout() async {
    _isBusy = true;
    notifyListeners();
    try {
      await _repository.logout();
    } catch (_) {
      // Always clear local session even if server is unreachable.
    } finally {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_kTokenKey);
      _clearSessionData();
      _isBusy = false;
      notifyListeners();
    }
  }

  void _clearSessionData() {
    _isGuest = false;
    _currentUser = null;
    _profile = null;
    _jobs = const [];
    _savedJobs = const [];
    _resumes = const [];
    _applications = const [];
    _conversations = const [];
    _messageCache.clear();
    _messageRevisions.clear();
    _notifications = const [];
    _notificationRevision++;
    _filter = const JobFilterQuery();
  }

  Future<void> refreshAllData() async {
    if (_currentUser == null) {
      await Future.wait([loadCategories(), loadJobs()]);
      return;
    }
    if (_currentUser?.role == 'admin' || _currentUser?.role == 'employer') {
      await Future.wait([
        loadCategories(),
        loadJobs(),
        loadConversations(),
        loadNotifications(),
      ]);
      return;
    }

    await Future.wait([
      loadCategories(),
      loadJobs(),
      loadProfile(),
      loadSavedJobs(),
      loadResumes(),
      loadApplications(),
      loadConversations(),
      loadNotifications(),
    ]);
  }

  Future<void> loadCategories() async {
    _categories = await _repository.fetchCategories();
    notifyListeners();
  }

  Future<void> loadJobs([JobFilterQuery? nextFilter]) async {
    if (nextFilter != null) {
      _filter = nextFilter;
    }
    _isLoadingJobs = true;
    notifyListeners();
    try {
      _jobs = await _repository.fetchJobs(_filter);
    } finally {
      _isLoadingJobs = false;
      notifyListeners();
    }
  }

  Future<JobModel> getJobDetail(int jobId) async {
    final detail = await _repository.fetchJobDetail(jobId);
    _jobs = _jobs.map((j) => j.id == jobId ? detail : j).toList();
    notifyListeners();
    return detail;
  }

  Future<CompanyModel> getCompanyDetail(int companyId) {
    return _repository.fetchCompanyDetail(companyId);
  }

  Future<void> loadProfile() async {
    final bundle = await _repository.fetchProfile();
    _currentUser = bundle.user.copyWith(avatarUrl: bundle.profile.avatarUrl);
    _profile = bundle.profile;
    notifyListeners();
  }

  Future<void> updateProfile({
    required String name,
    String? phone,
    required JobSeekerProfileModel updatedProfile,
  }) async {
    _isBusy = true;
    notifyListeners();
    try {
      final bundle = await _repository.updateProfile(
        name: name,
        phone: phone,
        profile: updatedProfile,
      );
      _currentUser = bundle.user.copyWith(avatarUrl: bundle.profile.avatarUrl);
      _profile = bundle.profile;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  Future<void> uploadAvatar({
    required String filename,
    String? filePath,
    Uint8List? bytes,
  }) async {
    _isBusy = true;
    notifyListeners();
    try {
      final result = await _repository.uploadAvatar(
        filename: filename,
        filePath: filePath,
        bytes: bytes,
      );
      _currentUser = result.user;
      if (result.profile != null) {
        _profile = result.profile;
      } else if (_profile != null) {
        _profile = _profile!.copyWith(avatarUrl: result.user.avatarUrl);
      }
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  Future<void> loadSavedJobs() async {
    _savedJobs = await _repository.fetchSavedJobs();
    notifyListeners();
  }

  Future<bool> toggleSaveJob(JobModel job) async {
    final nowSaved = await _repository.toggleSaveJob(
      job.id,
      currentlySaved: job.isSaved,
    );
    _jobs = _jobs
        .map((j) => j.id == job.id ? j.copyWith(isSaved: nowSaved) : j)
        .toList();
    if (nowSaved) {
      final updated = job.copyWith(isSaved: true);
      if (!_savedJobs.any((j) => j.id == job.id)) {
        _savedJobs = [updated, ..._savedJobs];
      }
    } else {
      _savedJobs = _savedJobs.where((j) => j.id != job.id).toList();
    }
    notifyListeners();
    return nowSaved;
  }

  Future<void> loadResumes() async {
    _resumes = await _repository.fetchResumes();
    notifyListeners();
  }

  Future<Uint8List> downloadResume(int resumeId) {
    return _repository.downloadResume(resumeId);
  }

  Future<ResumeModel> uploadResume({
    required String title,
    required String filename,
    String? filePath,
    Uint8List? bytes,
    int? fileSize,
    bool isDefault = false,
  }) async {
    _isBusy = true;
    notifyListeners();
    try {
      final created = await _repository.uploadResume(
        title: title,
        filename: filename,
        filePath: filePath,
        bytes: bytes,
        fileSize: fileSize,
        isDefault: isDefault,
      );
      await loadResumes();
      return created;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  Future<void> setDefaultResume(int resumeId) async {
    await _repository.setDefaultResume(resumeId);
    await loadResumes();
  }

  Future<ResumeModel> renameResume(int resumeId, String title) async {
    final updated = await _repository.renameResume(resumeId, title);
    _resumes = _resumes
        .map((resume) => resume.id == resumeId ? updated : resume)
        .toList();
    notifyListeners();
    return updated;
  }

  Future<void> deleteResume(int resumeId) async {
    await _repository.deleteResume(resumeId);
    final deleted = _resumes.where((resume) => resume.id == resumeId);
    final wasDefault = deleted.isNotEmpty && deleted.first.isDefault;
    final remaining = _resumes
        .where((resume) => resume.id != resumeId)
        .toList();
    if (wasDefault && remaining.isNotEmpty) {
      remaining.sort((a, b) {
        final aDate = a.createdAt ?? DateTime(2000);
        final bDate = b.createdAt ?? DateTime(2000);
        return bDate.compareTo(aDate);
      });
      final nextDefaultId = remaining.first.id;
      _resumes = remaining
          .map(
            (resume) => resume.copyWith(isDefault: resume.id == nextDefaultId),
          )
          .toList();
    } else {
      _resumes = remaining;
    }
    notifyListeners();
  }

  Future<void> loadApplications({String? status}) async {
    _applications = await _repository.fetchApplications(status: status);
    notifyListeners();
  }

  Future<ApplicationModel> applyForJob({
    required int jobId,
    required int resumeId,
    String? coverLetter,
  }) async {
    if (_currentUser?.role.trim().toLowerCase() != 'job_seeker') {
      throw ApiException(message: 'Sign in as a job seeker to apply.');
    }
    _isBusy = true;
    notifyListeners();
    try {
      final created = await _repository.applyForJob(
        jobId: jobId,
        resumeId: resumeId,
        coverLetter: coverLetter,
      );
      _jobs = _jobs
          .map(
            (j) => j.id == jobId
                ? j.copyWith(
                    hasApplied: true,
                    applicationStatus: created.status,
                  )
                : j,
          )
          .toList();
      _savedJobs = _savedJobs
          .map(
            (j) => j.id == jobId
                ? j.copyWith(
                    hasApplied: true,
                    applicationStatus: created.status,
                  )
                : j,
          )
          .toList();
      await Future.wait([loadApplications(), loadNotifications()]);
      return created;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  Future<void> withdrawApplication(int applicationId) async {
    final updated = await _repository.withdrawApplication(applicationId);
    _applications = _applications
        .map((a) => a.id == applicationId ? updated : a)
        .toList();
    _jobs = _jobs
        .map(
          (j) => j.id == updated.jobId
              ? j.copyWith(applicationStatus: updated.status)
              : j,
        )
        .toList();
    notifyListeners();
  }

  Future<void> loadConversations() async {
    _conversations = await _repository.fetchConversations();
    notifyListeners();
  }

  Future<ConversationModel> startApplicantConversation(
    int applicationId,
    UserModel applicant,
  ) async {
    final conversation = await _repository.startApplicantConversation(
      applicationId,
      applicant,
    );
    await loadConversations();
    return conversation;
  }

  List<MessageModel>? cachedMessages(int peerUserId) =>
      _messageCache[peerUserId];

  Future<List<MessageModel>> loadMessages(int peerUserId, {int? jobId}) async {
    final userId = _currentUser?.id;
    final revision = _messageRevisions[peerUserId] ?? 0;
    final list = await _repository.fetchMessages(peerUserId, jobId: jobId);
    if (_currentUser?.id != userId) return list;
    if ((_messageRevisions[peerUserId] ?? 0) == revision) {
      _messageCache[peerUserId] = List.unmodifiable(list);
    }
    if (_conversations.any(
      (c) => c.peerUser.id == peerUserId && c.unreadCount > 0,
    )) {
      _conversations = _conversations
          .map(
            (c) => c.peerUser.id == peerUserId ? c.copyWith(unreadCount: 0) : c,
          )
          .toList();
      notifyListeners();
    }
    return list;
  }

  Future<MessageModel> sendMessage({
    required int receiverId,
    int? jobId,
    required String body,
  }) async {
    final userId = _currentUser?.id;
    final msg = await _repository.sendMessage(
      receiverId: receiverId,
      jobId: jobId,
      body: body,
    );
    if (_currentUser?.id != userId) return msg;
    _messageRevisions[receiverId] = (_messageRevisions[receiverId] ?? 0) + 1;
    final cached = _messageCache[receiverId];
    if (cached != null && !cached.any((message) => message.id == msg.id)) {
      _messageCache[receiverId] = List.unmodifiable([...cached, msg]);
    }
    _conversations = _conversations
        .map(
          (c) => c.peerUser.id == receiverId ? c.copyWith(lastMessage: msg) : c,
        )
        .toList();
    notifyListeners();
    return msg;
  }

  Future<void> loadNotifications() async {
    final revision = ++_notificationRevision;
    final userId = _currentUser?.id;
    final notifications = await _repository.fetchNotifications();
    if (revision != _notificationRevision || userId != _currentUser?.id) return;
    _notifications = notifications;
    notifyListeners();
  }

  Future<void> markNotificationRead(int notificationId) async {
    await _repository.markNotificationRead(notificationId);
    _notificationRevision++;
    _notifications = _notifications
        .map(
          (n) =>
              n.id == notificationId ? n.copyWith(readAt: DateTime.now()) : n,
        )
        .toList();
    notifyListeners();
  }

  Future<void> markAllNotificationsRead() async {
    final userId = _currentUser?.id;
    final notificationIds = _notifications.map((n) => n.id).toSet();
    await _repository.markAllNotificationsRead();
    if (_currentUser?.id != userId) return;
    _notificationRevision++;
    final now = DateTime.now();
    _notifications = _notifications
        .map(
          (n) => notificationIds.contains(n.id)
              ? n.copyWith(readAt: n.readAt ?? now)
              : n,
        )
        .toList();
    notifyListeners();
  }

  Future<ApplicationModel> getNotificationApplication(int id) async {
    if (_isDemoMode) {
      return _applications.firstWhere((application) => application.id == id);
    }
    final prefix = _currentUser?.role == 'employer' ? '/employer' : '';
    final result = await _apiClient.get('$prefix/applications/$id');
    return ApplicationModel.fromJson(
      Map<String, dynamic>.from(result['data'] as Map),
    );
  }

  Future<void> submitReport({
    required String reportableType,
    required int reportableId,
    required String reason,
    String? details,
  }) {
    return _repository.submitReport(
      reportableType: reportableType,
      reportableId: reportableId,
      reason: reason,
      details: details,
    );
  }
}
