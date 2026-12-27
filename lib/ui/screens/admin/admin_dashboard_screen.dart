import 'dart:async';
import 'package:job_finder_app/l10n/app_localizations.dart';

import 'package:flutter/material.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/company_model.dart';
import '../../../data/models/job_model.dart';
import '../../../data/models/user_model.dart';
import '../../../data/repositories/admin_repository.dart';
import '../../../state/app_scope.dart';
import '../../widgets/profile_avatar.dart';
import 'admin_feedback_screen.dart';
import '../notifications/notifications_screen.dart';

enum _AdminSection {
  overview,
  jobs,
  jobSeekers,
  employers,
  companies,
  categories,
  reports,
  statistics,
  administratorAccess,
}

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  _AdminSection _section = _AdminSection.overview;
  final _searchController = TextEditingController();
  Timer? _searchDebounce;
  String? _jobStatusFilter;
  String? _userStatusFilter;
  bool? _companyVerifiedFilter;
  String? _reportStatusFilter;
  bool _isLoading = false;
  bool _initialLoadStarted = false;
  int _loadRequestId = 0;
  String? _error;
  AdminDashboardStats? _stats;
  AdminPage<JobModel>? _jobs;
  AdminPage<AdminUserRecord>? _users;
  AdminPage<AdminCompanyRecord>? _companies;
  List<CategoryModel> _categories = const [];
  AdminPage<AdminReportRecord>? _reports;
  int _page = 1;

  String get _sectionTitle => switch (_section) {
    _AdminSection.overview => 'Dashboard',
    _AdminSection.jobs => 'Job posts',
    _AdminSection.jobSeekers => 'Job seekers',
    _AdminSection.employers => 'Employers',
    _AdminSection.companies => 'Companies',
    _AdminSection.categories => 'Job categories',
    _AdminSection.reports => 'Reported jobs',
    _AdminSection.statistics => 'Reports & statistics',
    _AdminSection.administratorAccess => 'Administrator access',
  };

  bool get _hasCurrentSectionData => switch (_section) {
    _AdminSection.overview => _stats != null || _jobs != null,
    _AdminSection.jobs => _jobs != null,
    _AdminSection.jobSeekers || _AdminSection.employers => _users != null,
    _AdminSection.companies => _companies != null,
    _AdminSection.categories => _categories.isNotEmpty,
    _AdminSection.reports => _reports != null,
    _AdminSection.statistics => _stats != null,
    _AdminSection.administratorAccess => true,
  };

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialLoadStarted) {
      _initialLoadStarted = true;
      _loadSection();
    }
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadSection({int? page}) async {
    final admin = AppScope.of(context).adminRepository;
    final requestId = ++_loadRequestId;
    final section = _section;
    final sectionTitle = _sectionTitle;
    final nextPage = page ?? _page;
    final query = _searchController.text.trim();
    final jobStatusFilter = _jobStatusFilter;
    final userStatusFilter = _userStatusFilter;
    final companyVerifiedFilter = _companyVerifiedFilter;
    final reportStatusFilter = _reportStatusFilter;
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      switch (section) {
        case _AdminSection.overview:
          final stats = await admin.fetchStats();
          if (!mounted || requestId != _loadRequestId) return;
          final jobs = await admin.fetchJobs(page: 1);
          if (!mounted || requestId != _loadRequestId) return;
          setState(() {
            _stats = stats;
            _jobs = jobs;
          });
        case _AdminSection.jobs:
          final jobs = await admin.fetchJobs(
            query: query,
            status: jobStatusFilter,
            page: nextPage,
          );
          if (!mounted || requestId != _loadRequestId) return;
          setState(() => _jobs = jobs);
        case _AdminSection.jobSeekers:
          final users = await admin.fetchUsers(
            role: 'job_seeker',
            query: query,
            status: userStatusFilter,
            page: nextPage,
          );
          if (!mounted || requestId != _loadRequestId) return;
          setState(() => _users = users);
        case _AdminSection.employers:
          final users = await admin.fetchUsers(
            role: 'employer',
            query: query,
            status: userStatusFilter,
            page: nextPage,
          );
          if (!mounted || requestId != _loadRequestId) return;
          setState(() => _users = users);
        case _AdminSection.companies:
          final companies = await admin.fetchCompanies(
            query: query,
            verified: companyVerifiedFilter,
            page: nextPage,
          );
          if (!mounted || requestId != _loadRequestId) return;
          setState(() => _companies = companies);
        case _AdminSection.categories:
          final categories = await admin.fetchCategories();
          if (!mounted || requestId != _loadRequestId) return;
          setState(() => _categories = categories);
        case _AdminSection.reports:
          final reports = await admin.fetchReports(
            query: query,
            status: reportStatusFilter,
            page: nextPage,
          );
          if (!mounted || requestId != _loadRequestId) return;
          setState(() => _reports = reports);
        case _AdminSection.statistics:
          final stats = await admin.fetchStats();
          if (!mounted || requestId != _loadRequestId) return;
          setState(() => _stats = stats);
        case _AdminSection.administratorAccess:
          break;
      }
      _page = nextPage;
    } on ApiException catch (error) {
      if (mounted && requestId == _loadRequestId) {
        setState(() => _error = error.friendlyMessage);
      }
    } on FormatException catch (error) {
      if (mounted && requestId == _loadRequestId) {
        setState(() => _error = 'Unable to load $sectionTitle: $error');
      }
    } on TypeError catch (error) {
      if (mounted && requestId == _loadRequestId) {
        setState(() => _error = 'Unable to load $sectionTitle: $error');
      }
    } catch (error) {
      if (mounted && requestId == _loadRequestId) {
        setState(() => _error = 'Unable to load $sectionTitle: $error');
      }
    } finally {
      if (mounted && requestId == _loadRequestId) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _onSearchChanged() {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(Duration(milliseconds: 350), () {
      if (mounted) {
        _page = 1;
        _loadSection(page: 1);
      }
    });
  }

  void _updateFilters(VoidCallback update) {
    setState(update);
    _page = 1;
    _loadSection(page: 1);
  }

  void _selectSection(_AdminSection section, {bool? verified}) {
    if (_section == section) return;
    _searchDebounce?.cancel();
    setState(() {
      _section = section;
      _page = 1;
      _searchController.clear();
      if (section == _AdminSection.jobSeekers ||
          section == _AdminSection.employers) {
        _users = null;
        _userStatusFilter = null;
      }
      if (section == _AdminSection.companies) {
        _companies = null;
        _companyVerifiedFilter = verified;
      }
      _error = null;
    });
    _loadSection(page: 1);
  }

  Future<void> _performAction(
    Future<void> Function() action, {
    required String successMessage,
    bool refreshSharedData = true,
  }) async {
    if (_isLoading) return;
    final state = AppScope.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      await action();
      if (!mounted) return;
      messenger.showSnackBar(SnackBar(content: Text(tr(successMessage))));

      try {
        if (refreshSharedData) {
          // Other admin writes can affect several shared feeds.
          await state.refreshAllData();
        } else {
          // A category write only changes the category feed, so refresh only
          // the shared category cache.
          await state.loadCategories();
        }
      } catch (error) {
        if (!mounted) return;
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              tr(
                'The change was saved, but some app data could not refresh: $error',
              ),
            ),
          ),
        );
      }

      try {
        _stats = await state.adminRepository.fetchStats();
      } on ApiException catch (error) {
        if (!mounted) return;
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              tr(
                'The change was saved, but statistics did not refresh: ${error.friendlyMessage}',
              ),
            ),
          ),
        );
      } catch (error) {
        if (!mounted) return;
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              tr(
                'The change was saved, but statistics did not refresh: $error',
              ),
            ),
          ),
        );
      }
      if (!mounted) return;
      await _loadSection();
    } on ApiException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.friendlyMessage)));
      }
    } on FormatException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(tr('Action failed: $error'))));
      }
    } on TypeError catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(tr('Action failed: $error'))));
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(tr('Action failed: $error'))));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<String?> _askForNote({
    required String title,
    required String label,
  }) async {
    final controller = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr(title)),
        content: TextField(
          controller: controller,
          maxLength: 500,
          maxLines: 3,
          decoration: InputDecoration(labelText: tr(label)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(tr('Cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: Text(tr('Continue')),
          ),
        ],
      ),
    );
    controller.dispose();
    return result;
  }

  Future<String?> _askForCategoryName({String? initialValue}) async {
    return showDialog<String>(
      context: context,
      builder: (context) => _CategoryNameDialog(initialValue: initialValue),
    );
  }

  Future<bool> _confirm(String title, String message) async {
    return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(tr(title)),
            content: Text(tr(message)),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(tr('Cancel')),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text(tr('Confirm')),
              ),
            ],
          ),
        ) ??
        false;
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final isWide = MediaQuery.sizeOf(context).width >= 980;
    return PopScope(
      canPop: _section == _AdminSection.overview,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _selectSection(_AdminSection.overview);
      },
      child: Scaffold(
        key: _scaffoldKey,
        appBar: AppBar(
          automaticallyImplyLeading: false,
          leading: isWide
              ? null
              : IconButton(
                  tooltip: tr(
                    _section == _AdminSection.overview
                        ? 'Open navigation menu'
                        : 'Back to dashboard',
                  ),
                  onPressed: () {
                    if (_section == _AdminSection.overview) {
                      _scaffoldKey.currentState?.openDrawer();
                    } else {
                      _selectSection(_AdminSection.overview);
                    }
                  },
                  icon: Icon(
                    _section == _AdminSection.overview
                        ? Icons.menu_rounded
                        : Icons.arrow_back_rounded,
                  ),
                ),
          title: Text(
            tr(_sectionTitle),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          toolbarHeight: 64,
          backgroundColor: Theme.of(context).colorScheme.surface,
          surfaceTintColor: Colors.transparent,
          bottom: PreferredSize(
            preferredSize: Size.fromHeight(1),
            child: Divider(height: 1),
          ),
          actions: [
            IconButton(
              tooltip: tr('Notifications'),
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => const NotificationsScreen(),
                ),
              ),
              icon: Badge(
                isLabelVisible: state.unreadNotificationsCount > 0,
                label: Text('${state.unreadNotificationsCount}'),
                child: const Icon(Icons.notifications_none_rounded),
              ),
            ),
            IconButton(
              tooltip: tr('Feedback'),
              icon: const Icon(Icons.feedback_outlined),
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => const AdminFeedbackScreen(),
                ),
              ),
            ),
            if (!isWide && _section != _AdminSection.overview)
              IconButton(
                tooltip: tr('Open navigation menu'),
                onPressed: () => _scaffoldKey.currentState?.openDrawer(),
                icon: Icon(Icons.menu_rounded),
              ),
            IconButton(
              tooltip: tr('Refresh'),
              onPressed: _isLoading ? null : () => _loadSection(),
              icon: Icon(Icons.refresh_rounded),
            ),
            if (isWide)
              Padding(
                padding: EdgeInsets.symmetric(vertical: 14, horizontal: 4),
                child: VerticalDivider(width: 1),
              ),
            if (isWide)
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 8),
                child: ProfileAvatar(
                  name: state.currentUser?.name ?? 'Admin',
                  imageUrl: state.currentUser?.avatarUrl,
                  radius: 17,
                  backgroundColor: AppTheme.primary.withValues(alpha: 0.1),
                ),
              ),
            IconButton(
              tooltip: tr('Sign out'),
              onPressed: state.logout,
              icon: Icon(Icons.logout_rounded),
            ),
            SizedBox(width: 8),
          ],
        ),
        drawer: isWide
            ? null
            : Drawer(
                child: SafeArea(
                  child: _AdminNavigation(
                    selected: _section,
                    onSelected: (section) {
                      _scaffoldKey.currentState?.closeDrawer();
                      _selectSection(section);
                    },
                  ),
                ),
              ),
        body: Row(
          children: [
            if (isWide)
              SizedBox(
                width: 240,
                child: _AdminNavigation(
                  selected: _section,
                  onSelected: _selectSection,
                ),
              ),
            Expanded(
              child: Column(
                children: [
                  if (_isLoading) LinearProgressIndicator(minHeight: 2),
                  Expanded(child: _buildContent()),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildJobsSection({bool isLoading = false}) {
    return _JobsSection(
      jobs: _jobs,
      searchController: _searchController,
      isLoading: isLoading,
      statusFilter: _jobStatusFilter,
      onSearchChanged: _onSearchChanged,
      onStatusFilterChanged: (status) =>
          _updateFilters(() => _jobStatusFilter = status),
      onModerate: (job, status) async {
        final note = await _askForNote(
          title: '${status == 'published' ? 'Approve' : 'Reject'} job post',
          label: 'Note for employer (optional)',
        );
        if (note == null) return;
        await _performAction(
          () => AppScope.of(
            context,
          ).adminRepository.moderateJob(job.id, status: status, note: note),
          successMessage:
              'Job post ${status == 'published' ? 'approved' : 'rejected'}.',
        );
      },
      onDelete: (job) async {
        if (!await _confirm(
          'Delete job post?',
          'Delete "${job.title}" permanently? This cannot be undone.',
        )) {
          return;
        }
        await _performAction(
          () => AppScope.of(context).adminRepository.deleteJob(job.id),
          successMessage: 'Job post deleted.',
        );
      },
      onPageChanged: (page) => _loadSection(page: page),
    );
  }

  Widget _buildContent() {
    if (_error != null) {
      return _LoadError(message: _error!, onRetry: () => _loadSection());
    }
    if (_isLoading && !_hasCurrentSectionData) {
      if (_section == _AdminSection.jobs) {
        return _buildJobsSection(isLoading: true);
      }
      return Center(child: CircularProgressIndicator());
    }
    return switch (_section) {
      _AdminSection.overview => _OverviewSection(
        stats: _stats,
        jobs: _jobs?.items ?? const [],
        onOpenSection: (section) => _selectSection(
          section,
          verified: section == _AdminSection.companies ? true : null,
        ),
      ),
      _AdminSection.jobs => _buildJobsSection(isLoading: _isLoading),
      _AdminSection.jobSeekers || _AdminSection.employers => _UsersSection(
        users: _users,
        role: _section == _AdminSection.jobSeekers ? 'job seeker' : 'employer',
        searchController: _searchController,
        statusFilter: _userStatusFilter,
        onSearchChanged: _onSearchChanged,
        onStatusFilterChanged: (status) =>
            _updateFilters(() => _userStatusFilter = status),
        onStatusChanged: (record, status) async {
          if (status == 'suspended' &&
              !await _confirm(
                'Suspend account?',
                'This user will lose access to JobConnect until restored.',
              )) {
            return;
          }
          await _performAction(
            () => AppScope.of(
              context,
            ).adminRepository.updateUserStatus(record.user.id, status: status),
            successMessage: 'Account status updated.',
          );
        },
        onPageChanged: (page) => _loadSection(page: page),
      ),
      _AdminSection.companies => _CompaniesSection(
        companies: _companies,
        searchController: _searchController,
        verifiedFilter: _companyVerifiedFilter,
        onSearchChanged: _onSearchChanged,
        onVerifiedFilterChanged: (verified) =>
            _updateFilters(() => _companyVerifiedFilter = verified),
        onVerificationChanged: (record, verified) async {
          if (!verified &&
              !await _confirm(
                'Remove company verification?',
                'The verification badge will no longer appear on this company.',
              )) {
            return;
          }
          await _performAction(
            () =>
                AppScope.of(context).adminRepository.updateCompanyVerification(
                  record.company.id,
                  verified: verified,
                ),
            successMessage: verified
                ? 'Company verified.'
                : 'Company verification removed.',
          );
        },
        onPageChanged: (page) => _loadSection(page: page),
      ),
      _AdminSection.categories => _CategoriesSection(
        categories: _categories.where((category) {
          final query = _searchController.text.trim().toLowerCase();
          return query.isEmpty ||
              category.name.toLowerCase().contains(query) ||
              category.slug.toLowerCase().contains(query);
        }).toList(),
        searchController: _searchController,
        onSearchChanged: () => setState(() {}),
        onAdd: () async {
          final name = await _askForCategoryName();
          if (name == null) return;
          await _performAction(
            () async {
              await AppScope.of(
                context,
              ).adminRepository.createCategory(name: name);
            },
            successMessage: 'Category added.',
            refreshSharedData: false,
          );
        },
        onEdit: (category) async {
          final name = await _askForCategoryName(initialValue: category.name);
          if (name == null) return;
          await _performAction(
            () async {
              await AppScope.of(
                context,
              ).adminRepository.updateCategory(category.id, name: name);
            },
            successMessage: 'Category updated.',
            refreshSharedData: false,
          );
        },
        onActiveChanged: (category, isActive) => _performAction(
          () async {
            await AppScope.of(context).adminRepository.updateCategory(
              category.id,
              name: category.name,
              isActive: isActive,
            );
          },
          successMessage: isActive
              ? 'Category activated.'
              : 'Category deactivated.',
          refreshSharedData: false,
        ),
        onDelete: (category) async {
          if (!await _confirm(
            'Delete category?',
            'Delete "${category.name}"? Categories with assigned jobs cannot be deleted.',
          )) {
            return;
          }
          await _performAction(
            () => AppScope.of(
              context,
            ).adminRepository.deleteCategory(category.id),
            successMessage: 'Category deleted.',
            refreshSharedData: false,
          );
        },
      ),
      _AdminSection.reports => _ReportsSection(
        reports: _reports,
        searchController: _searchController,
        statusFilter: _reportStatusFilter,
        onSearchChanged: _onSearchChanged,
        onStatusFilterChanged: (status) =>
            _updateFilters(() => _reportStatusFilter = status),
        onUpdate: (report, status) async {
          final note = await _askForNote(
            title: 'Update report',
            label: 'Admin note (optional)',
          );
          if (note == null) return;
          await _performAction(
            () => AppScope.of(context).adminRepository.updateReport(
              report.id,
              status: status,
              note: note,
            ),
            successMessage: 'Report marked $status.',
          );
        },
        onPageChanged: (page) => _loadSection(page: page),
      ),
      _AdminSection.statistics => _StatisticsSection(stats: _stats),
      _AdminSection.administratorAccess => _AdministratorAccessSection(
        user: AppScope.of(context).currentUser,
      ),
    };
  }
}

class _CategoryNameDialog extends StatefulWidget {
  const _CategoryNameDialog({this.initialValue});

  final String? initialValue;

  @override
  State<_CategoryNameDialog> createState() => _CategoryNameDialogState();
}

class _CategoryNameDialogState extends State<_CategoryNameDialog> {
  late String _value = widget.initialValue ?? '';
  String? _errorText;

  void _save() {
    final name = _value.trim();
    if (name.isEmpty) {
      setState(() => _errorText = tr('Enter a category name.'));
      return;
    }
    Navigator.of(context).pop(name);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        tr(widget.initialValue == null ? 'Add job category' : 'Edit category'),
      ),
      content: TextFormField(
        initialValue: widget.initialValue,
        autofocus: true,
        maxLength: 120,
        decoration: InputDecoration(
          labelText: tr('Category name'),
          errorText: _errorText,
        ),
        onChanged: (value) {
          _value = value;
          if (_errorText != null) setState(() => _errorText = null);
        },
        onFieldSubmitted: (_) => _save(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(tr('Cancel')),
        ),
        FilledButton(onPressed: _save, child: Text(tr('Save'))),
      ],
    );
  }
}

class _AdminNavigation extends StatelessWidget {
  const _AdminNavigation({required this.selected, required this.onSelected});

  final _AdminSection selected;
  final ValueChanged<_AdminSection> onSelected;

  static const _items = [
    (
      section: _AdminSection.overview,
      label: 'Dashboard',
      icon: Icons.dashboard_outlined,
    ),
    (
      section: _AdminSection.jobs,
      label: 'Job posts',
      icon: Icons.work_outline_rounded,
    ),
    (
      section: _AdminSection.jobSeekers,
      label: 'Job seekers',
      icon: Icons.people_outline_rounded,
    ),
    (
      section: _AdminSection.employers,
      label: 'Employers',
      icon: Icons.people_alt_outlined,
    ),
    (
      section: _AdminSection.companies,
      label: 'Companies',
      icon: Icons.business_outlined,
    ),
    (
      section: _AdminSection.categories,
      label: 'Categories',
      icon: Icons.category_outlined,
    ),
    (
      section: _AdminSection.reports,
      label: 'Reported jobs',
      icon: Icons.flag_outlined,
    ),
    (
      section: _AdminSection.statistics,
      label: 'Reports & stats',
      icon: Icons.bar_chart_rounded,
    ),
    (
      section: _AdminSection.administratorAccess,
      label: 'Administrator access',
      icon: Icons.admin_panel_settings_outlined,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border(
          right: BorderSide(
            color: Theme.of(context).colorScheme.outlineVariant,
          ),
        ),
      ),
      child: ListView(
        padding: EdgeInsets.fromLTRB(14, 20, 14, 20),
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(8, 2, 8, 22),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppTheme.primary,
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Icon(
                    Icons.work_outline_rounded,
                    color: Colors.white,
                    size: 22,
                  ),
                ),
                SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tr('JobConnect'),
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        tr('ADMIN WORKSPACE'),
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                          fontSize: 9,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          for (final item in _items)
            ListTile(
              minTileHeight: 48,
              contentPadding: EdgeInsets.symmetric(horizontal: 14),
              selected: selected == item.section,
              selectedColor: AppTheme.primary,
              selectedTileColor: AppTheme.primary.withValues(alpha: 0.09),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              leading: Icon(item.icon, size: 20),
              title: Text(
                item.label,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: selected == item.section
                      ? FontWeight.w700
                      : FontWeight.w500,
                ),
              ),
              onTap: () => onSelected(item.section),
            ),
          SizedBox(height: 20),
          Divider(height: 1),
          SizedBox(height: 16),
          Container(
            margin: EdgeInsets.symmetric(horizontal: 4),
            padding: EdgeInsets.all(13),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.lock_outline_rounded,
                  size: 18,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
                SizedBox(width: 9),
                Expanded(
                  child: Text(
                    tr('API-enforced permissions'),
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _OverviewSection extends StatelessWidget {
  const _OverviewSection({
    required this.stats,
    required this.jobs,
    required this.onOpenSection,
  });

  final AdminDashboardStats? stats;
  final List<JobModel> jobs;
  final ValueChanged<_AdminSection> onOpenSection;

  @override
  Widget build(BuildContext context) {
    final value = stats;
    if (value == null) {
      return const _LoadError(message: 'Statistics not loaded.');
    }
    final metrics = [
      (
        'Total users',
        value.totalUsers,
        Icons.people_outline,
        Color(0xFF5C8DFF),
        null,
      ),
      (
        'Job seekers',
        value.jobSeekers,
        Icons.person_search_outlined,
        AppTheme.accent,
        _AdminSection.jobSeekers,
      ),
      (
        'Employers',
        value.employers,
        Icons.business_outlined,
        AppTheme.gold,
        _AdminSection.employers,
      ),
      (
        'Job posts',
        value.totalJobs,
        Icons.work_outline,
        AppTheme.primaryLight,
        _AdminSection.jobs,
      ),
      (
        'Open reports',
        value.openReports,
        Icons.flag_outlined,
        Colors.redAccent,
        null,
      ),
      (
        'Verified companies',
        value.verifiedCompanies,
        Icons.verified_outlined,
        AppTheme.accent,
        _AdminSection.companies,
      ),
      (
        'Applications',
        value.applications,
        Icons.description_outlined,
        Color(0xFFB084F5),
        null,
      ),
      (
        'Suspended users',
        value.suspendedUsers,
        Icons.person_off_outlined,
        Colors.redAccent,
        null,
      ),
    ];

    return ListView(
      padding: EdgeInsets.fromLTRB(28, 26, 28, 32),
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tr('Platform overview'),
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                    ),
                  ),
                  SizedBox(height: 5),
                  Text(
                    tr('Manage users, moderation, and platform activity.'),
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(width: 12),
            if (MediaQuery.sizeOf(context).width >= 820) const _OverviewLabel(),
          ],
        ),
        SizedBox(height: 22),
        LayoutBuilder(
          builder: (context, constraints) {
            final columns = constraints.maxWidth >= 1200
                ? 4
                : constraints.maxWidth >= 700
                ? 2
                : 1;
            final itemWidth =
                (constraints.maxWidth - (columns - 1) * 14) / columns;
            return Wrap(
              spacing: 14,
              runSpacing: 14,
              children: [
                for (final metric in metrics)
                  SizedBox(
                    width: itemWidth,
                    child: _MetricCard(
                      label: metric.$1,
                      value: '${metric.$2}',
                      icon: metric.$3,
                      color: metric.$4,
                      onTap: metric.$5 == null
                          ? null
                          : () => onOpenSection(metric.$5!),
                    ),
                  ),
              ],
            );
          },
        ),
        SizedBox(height: 22),
        LayoutBuilder(
          builder: (context, constraints) {
            final statusPanel = _Panel(
              title: 'Job post status',
              trailing: TextButton(
                onPressed: () => onOpenSection(_AdminSection.jobs),
                child: Text(tr('Review posts')),
              ),
              child: Column(
                children: [
                  _StatusBar(
                    label: 'Published',
                    count: value.publishedJobs,
                    total: value.totalJobs,
                    color: AppTheme.accent,
                  ),
                  if (value.scheduledJobs > 0) ...[
                    const SizedBox(height: 18),
                    _StatusBar(
                      label: 'Scheduled',
                      count: value.scheduledJobs,
                      total: value.totalJobs,
                      color: AppTheme.primary,
                    ),
                  ],
                  if (value.expiredJobs > 0) ...[
                    const SizedBox(height: 18),
                    _StatusBar(
                      label: 'Expired',
                      count: value.expiredJobs,
                      total: value.totalJobs,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ],
                  SizedBox(height: 18),
                  _StatusBar(
                    label: 'Draft / awaiting review',
                    count: value.draftJobs,
                    total: value.totalJobs,
                    color: AppTheme.gold,
                  ),
                  SizedBox(height: 18),
                  _StatusBar(
                    label: 'Rejected or closed',
                    count: value.rejectedJobs + value.closedJobs,
                    total: value.totalJobs,
                    color: Colors.redAccent,
                  ),
                ],
              ),
            );
            final latestJobsPanel = _Panel(
              title: 'Latest job posts',
              trailing: TextButton(
                onPressed: () => onOpenSection(_AdminSection.jobs),
                child: Text(tr('View all')),
              ),
              child: jobs.isEmpty
                  ? const _InlineEmpty(message: 'No jobs are available.')
                  : Column(
                      children: [
                        for (final job in jobs.take(5)) _LatestJobRow(job: job),
                      ],
                    ),
            );

            if (constraints.maxWidth >= 1100) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 5, child: statusPanel),
                  SizedBox(width: 16),
                  Expanded(flex: 7, child: latestJobsPanel),
                ],
              );
            }
            return Column(
              children: [statusPanel, SizedBox(height: 16), latestJobsPanel],
            );
          },
        ),
      ],
    );
  }
}

class _OverviewLabel extends StatelessWidget {
  const _OverviewLabel();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 11, vertical: 8),
      decoration: BoxDecoration(
        color: AppTheme.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.insights_rounded, size: 15, color: AppTheme.primary),
          SizedBox(width: 6),
          Text(
            tr('ADMIN OVERVIEW'),
            style: TextStyle(
              color: AppTheme.primary,
              fontSize: 10,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _JobsSection extends StatelessWidget {
  const _JobsSection({
    required this.jobs,
    required this.searchController,
    required this.isLoading,
    required this.statusFilter,
    required this.onSearchChanged,
    required this.onStatusFilterChanged,
    required this.onModerate,
    required this.onDelete,
    required this.onPageChanged,
  });

  final AdminPage<JobModel>? jobs;
  final TextEditingController searchController;
  final bool isLoading;
  final String? statusFilter;
  final VoidCallback onSearchChanged;
  final ValueChanged<String?> onStatusFilterChanged;
  final Future<void> Function(JobModel, String) onModerate;
  final ValueChanged<JobModel> onDelete;
  final ValueChanged<int> onPageChanged;

  @override
  Widget build(BuildContext context) {
    final data = jobs;
    return ListView(
      padding: EdgeInsets.all(24),
      children: [
        _SearchBox(
          controller: searchController,
          hint: 'Search job posts',
          onChanged: onSearchChanged,
        ),
        SizedBox(height: 12),
        DropdownButtonFormField<String>(
          initialValue: statusFilter ?? 'all',
          decoration: InputDecoration(labelText: tr('Filter by status')),
          items: [
            DropdownMenuItem(value: 'all', child: Text(tr('All statuses'))),
            DropdownMenuItem(value: 'draft', child: Text(tr('Draft'))),
            DropdownMenuItem(value: 'published', child: Text(tr('Published'))),
            DropdownMenuItem(value: 'scheduled', child: Text(tr('Scheduled'))),
            DropdownMenuItem(value: 'expired', child: Text(tr('Expired'))),
            DropdownMenuItem(value: 'rejected', child: Text(tr('Rejected'))),
            DropdownMenuItem(value: 'closed', child: Text(tr('Closed'))),
          ],
          onChanged: (value) =>
              onStatusFilterChanged(value == 'all' ? null : value),
        ),
        SizedBox(height: 16),
        if (data == null && isLoading)
          Padding(
            padding: EdgeInsets.symmetric(vertical: 40),
            child: Column(
              children: [
                CircularProgressIndicator(),
                SizedBox(height: 12),
                Text(tr('Loading job posts...')),
              ],
            ),
          )
        else if (data == null || data.items.isEmpty)
          const _InlineEmpty(message: 'No job posts found.')
        else ...[
          for (final job in data.items)
            Padding(
              padding: EdgeInsets.only(bottom: 12),
              child: _Panel(
                title: job.title,
                trailing: _StatusPill(status: job.status),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${job.company?.name ?? 'Company not provided'}  ·  ${job.location}',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                    if (job.salaryType != null ||
                        job.salaryMin != null ||
                        job.salaryMax != null ||
                        job.isSalaryNegotiable) ...[
                      SizedBox(height: 7),
                      Text(
                        tr(
                          Formatters.salaryRange(
                            min: job.salaryMin,
                            max: job.salaryMax,
                            salaryType: job.salaryType,
                            currency: job.salaryCurrency,
                            isNegotiable: job.isSalaryNegotiable,
                          ),
                        ),
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onSurface,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                    SizedBox(height: 12),
                    Wrap(
                      alignment: WrapAlignment.end,
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        IconButton(
                          tooltip: tr('Delete job post'),
                          onPressed: () => onDelete(job),
                          icon: Icon(Icons.delete_outline_rounded),
                        ),
                        OutlinedButton.icon(
                          onPressed: () => onModerate(job, 'rejected'),
                          icon: Icon(Icons.close_rounded, size: 18),
                          label: Text(tr('Reject')),
                        ),
                        FilledButton.icon(
                          onPressed: () => onModerate(job, 'published'),
                          icon: Icon(Icons.check_rounded, size: 18),
                          label: Text(tr('Approve')),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          _Pagination(page: data, onPageChanged: onPageChanged),
        ],
      ],
    );
  }
}

class _UsersSection extends StatelessWidget {
  const _UsersSection({
    required this.users,
    required this.role,
    required this.searchController,
    required this.statusFilter,
    required this.onSearchChanged,
    required this.onStatusFilterChanged,
    required this.onStatusChanged,
    required this.onPageChanged,
  });

  final AdminPage<AdminUserRecord>? users;
  final String role;
  final TextEditingController searchController;
  final String? statusFilter;
  final VoidCallback onSearchChanged;
  final ValueChanged<String?> onStatusFilterChanged;
  final Future<void> Function(AdminUserRecord, String) onStatusChanged;
  final ValueChanged<int> onPageChanged;

  @override
  Widget build(BuildContext context) {
    final data = users;
    return ListView(
      padding: EdgeInsets.all(24),
      children: [
        _SearchBox(
          controller: searchController,
          hint: 'Search $role accounts by name or email',
          onChanged: onSearchChanged,
        ),
        SizedBox(height: 12),
        DropdownButtonFormField<String>(
          initialValue: statusFilter ?? 'all',
          decoration: InputDecoration(labelText: tr('Filter by status')),
          items: [
            DropdownMenuItem(value: 'all', child: Text(tr('All accounts'))),
            DropdownMenuItem(value: 'active', child: Text(tr('Active'))),
            DropdownMenuItem(value: 'suspended', child: Text(tr('Suspended'))),
          ],
          onChanged: (value) =>
              onStatusFilterChanged(value == 'all' ? null : value),
        ),
        SizedBox(height: 16),
        if (data == null || data.items.isEmpty)
          _InlineEmpty(message: 'No $role accounts found.')
        else ...[
          for (final record in data.items)
            Padding(
              padding: EdgeInsets.only(bottom: 10),
              child: _Panel(
                title: record.user.name,
                trailing: _AccountStatus(isActive: record.user.isActive),
                child: Row(
                  children: [
                    ProfileAvatar(
                      name: record.user.name,
                      imageUrl: record.user.avatarUrl,
                      radius: 22,
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        [
                          record.user.email,
                          if (record.location != null) record.location!,
                          if (record.companyName != null) record.companyName!,
                        ].join('  ·  '),
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                    SizedBox(width: 8),
                    OutlinedButton(
                      onPressed: () => onStatusChanged(
                        record,
                        record.user.isActive ? 'suspended' : 'active',
                      ),
                      child: Text(
                        tr(record.user.isActive ? 'Suspend' : 'Restore'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          _Pagination(page: data, onPageChanged: onPageChanged),
        ],
      ],
    );
  }
}

class _CompaniesSection extends StatelessWidget {
  const _CompaniesSection({
    required this.companies,
    required this.searchController,
    required this.verifiedFilter,
    required this.onSearchChanged,
    required this.onVerifiedFilterChanged,
    required this.onVerificationChanged,
    required this.onPageChanged,
  });

  final AdminPage<AdminCompanyRecord>? companies;
  final TextEditingController searchController;
  final bool? verifiedFilter;
  final VoidCallback onSearchChanged;
  final ValueChanged<bool?> onVerifiedFilterChanged;
  final Future<void> Function(AdminCompanyRecord, bool) onVerificationChanged;
  final ValueChanged<int> onPageChanged;

  @override
  Widget build(BuildContext context) {
    final data = companies;
    return ListView(
      padding: EdgeInsets.all(24),
      children: [
        _SearchBox(
          controller: searchController,
          hint: 'Search companies by name or location',
          onChanged: onSearchChanged,
        ),
        SizedBox(height: 12),
        DropdownButtonFormField<String>(
          initialValue: verifiedFilter == null
              ? 'all'
              : verifiedFilter!
              ? 'verified'
              : 'unverified',
          decoration: InputDecoration(labelText: tr('Verification status')),
          items: [
            DropdownMenuItem(value: 'all', child: Text(tr('All companies'))),
            DropdownMenuItem(value: 'verified', child: Text(tr('Verified'))),
            DropdownMenuItem(
              value: 'unverified',
              child: Text(tr('Not verified')),
            ),
          ],
          onChanged: (value) => onVerifiedFilterChanged(switch (value) {
            'verified' => true,
            'unverified' => false,
            _ => null,
          }),
        ),
        SizedBox(height: 16),
        if (data == null || data.items.isEmpty)
          const _InlineEmpty(message: 'No companies found.')
        else ...[
          for (final record in data.items)
            Padding(
              padding: EdgeInsets.only(bottom: 12),
              child: _Panel(
                title: record.company.name,
                trailing: _CompanyStatus(isVerified: record.company.isVerified),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${record.owner.name} · ${record.jobsCount} jobs · ${record.company.location ?? 'Location not set'}',
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                    SizedBox(width: 8),
                    OutlinedButton.icon(
                      onPressed: () => onVerificationChanged(
                        record,
                        !record.company.isVerified,
                      ),
                      icon: Icon(Icons.verified_outlined, size: 18),
                      label: Text(
                        record.company.isVerified ? 'Unverify' : 'Verify',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          _Pagination(page: data, onPageChanged: onPageChanged),
        ],
      ],
    );
  }
}

class _CategoriesSection extends StatelessWidget {
  const _CategoriesSection({
    required this.categories,
    required this.searchController,
    required this.onSearchChanged,
    required this.onAdd,
    required this.onEdit,
    required this.onActiveChanged,
    required this.onDelete,
  });

  final List<CategoryModel> categories;
  final TextEditingController searchController;
  final VoidCallback onSearchChanged;
  final VoidCallback onAdd;
  final ValueChanged<CategoryModel> onEdit;
  final void Function(CategoryModel, bool) onActiveChanged;
  final ValueChanged<CategoryModel> onDelete;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: EdgeInsets.all(24),
      children: [
        _SearchBox(
          controller: searchController,
          hint: 'Search categories',
          onChanged: onSearchChanged,
        ),
        SizedBox(height: 12),
        Align(
          alignment: Alignment.centerRight,
          child: FilledButton.icon(
            onPressed: onAdd,
            icon: Icon(Icons.add_rounded),
            label: Text(tr('Add category')),
          ),
        ),
        SizedBox(height: 12),
        if (categories.isEmpty)
          const _InlineEmpty(message: 'No job categories found.')
        else
          for (final category in categories)
            Padding(
              padding: EdgeInsets.only(bottom: 10),
              child: _Panel(
                title: category.name,
                trailing: Text(
                  '${category.jobsCount} jobs · ${category.isActive ? 'Active' : 'Inactive'}',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        category.slug,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                    Switch(
                      value: category.isActive,
                      onChanged: (active) => onActiveChanged(category, active),
                    ),
                    IconButton(
                      tooltip: tr('Edit category'),
                      onPressed: () => onEdit(category),
                      icon: Icon(Icons.edit_outlined),
                    ),
                    IconButton(
                      tooltip: tr('Delete category'),
                      onPressed: () => onDelete(category),
                      icon: Icon(Icons.delete_outline_rounded),
                    ),
                  ],
                ),
              ),
            ),
      ],
    );
  }
}

class _ReportsSection extends StatelessWidget {
  const _ReportsSection({
    required this.reports,
    required this.searchController,
    required this.statusFilter,
    required this.onSearchChanged,
    required this.onStatusFilterChanged,
    required this.onUpdate,
    required this.onPageChanged,
  });

  final AdminPage<AdminReportRecord>? reports;
  final TextEditingController searchController;
  final String? statusFilter;
  final VoidCallback onSearchChanged;
  final ValueChanged<String?> onStatusFilterChanged;
  final Future<void> Function(AdminReportRecord, String) onUpdate;
  final ValueChanged<int> onPageChanged;

  @override
  Widget build(BuildContext context) {
    final data = reports;
    return ListView(
      padding: EdgeInsets.all(24),
      children: [
        _SearchBox(
          controller: searchController,
          hint: 'Search reports by reason or reporter',
          onChanged: onSearchChanged,
        ),
        SizedBox(height: 12),
        DropdownButtonFormField<String>(
          initialValue: statusFilter ?? 'all',
          decoration: InputDecoration(labelText: tr('Filter by status')),
          items: [
            DropdownMenuItem(value: 'all', child: Text(tr('All reports'))),
            DropdownMenuItem(value: 'open', child: Text(tr('Open'))),
            DropdownMenuItem(value: 'reviewed', child: Text(tr('Reviewed'))),
            DropdownMenuItem(value: 'resolved', child: Text(tr('Resolved'))),
            DropdownMenuItem(value: 'dismissed', child: Text(tr('Dismissed'))),
          ],
          onChanged: (value) =>
              onStatusFilterChanged(value == 'all' ? null : value),
        ),
        SizedBox(height: 16),
        if (data == null || data.items.isEmpty)
          const _InlineEmpty(message: 'No reports found.')
        else ...[
          for (final report in data.items)
            Padding(
              padding: EdgeInsets.only(bottom: 12),
              child: _Panel(
                title: report.reason,
                trailing: _StatusPill(status: report.status),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        ProfileAvatar(
                          name: report.reporter.name,
                          imageUrl: report.reporter.avatarUrl,
                          radius: 14,
                        ),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            tr(
                              'Reported ${report.reportableType} #${report.reportableId} by ${report.reporter.name}',
                            ),
                            style: TextStyle(
                              color: Theme.of(
                                context,
                              ).colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (report.description?.isNotEmpty == true) ...[
                      SizedBox(height: 8),
                      Text(report.description!),
                    ],
                    SizedBox(height: 12),
                    Wrap(
                      alignment: WrapAlignment.end,
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        OutlinedButton(
                          onPressed: () => onUpdate(report, 'dismissed'),
                          child: Text(tr('Dismiss')),
                        ),
                        OutlinedButton(
                          onPressed: () => onUpdate(report, 'reviewed'),
                          child: Text(tr('Mark reviewed')),
                        ),
                        FilledButton(
                          onPressed: () => onUpdate(report, 'resolved'),
                          child: Text(tr('Resolve')),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          _Pagination(page: data, onPageChanged: onPageChanged),
        ],
      ],
    );
  }
}

class _StatisticsSection extends StatelessWidget {
  const _StatisticsSection({required this.stats});

  final AdminDashboardStats? stats;

  @override
  Widget build(BuildContext context) {
    final data = stats;
    if (data == null) {
      return const _LoadError(message: 'Statistics not loaded.');
    }
    final metrics = [
      ('Users', data.totalUsers, Icons.people_outline, Color(0xFF5C8DFF)),
      (
        'Job seekers',
        data.jobSeekers,
        Icons.person_search_outlined,
        AppTheme.accent,
      ),
      ('Employers', data.employers, Icons.business_outlined, AppTheme.gold),
      (
        'Companies',
        data.companies,
        Icons.domain_outlined,
        AppTheme.primaryLight,
      ),
      (
        'Verified companies',
        data.verifiedCompanies,
        Icons.verified_outlined,
        AppTheme.accent,
      ),
      ('All job posts', data.totalJobs, Icons.work_outline, Color(0xFF5C8DFF)),
      (
        'Published jobs',
        data.publishedJobs,
        Icons.check_circle_outline,
        AppTheme.accent,
      ),
      ('Draft jobs', data.draftJobs, Icons.edit_note_rounded, AppTheme.gold),
      (
        'Closed jobs',
        data.closedJobs,
        Icons.work_history_outlined,
        Theme.of(context).colorScheme.onSurfaceVariant,
      ),
      (
        'Rejected jobs',
        data.rejectedJobs,
        Icons.block_outlined,
        Colors.redAccent,
      ),
      (
        'Applications',
        data.applications,
        Icons.description_outlined,
        Color(0xFFB084F5),
      ),
      (
        'Pending applications',
        data.pendingApplications,
        Icons.hourglass_top,
        AppTheme.gold,
      ),
      ('Open reports', data.openReports, Icons.flag_outlined, Colors.redAccent),
      (
        'Suspended users',
        data.suspendedUsers,
        Icons.person_off_outlined,
        Colors.redAccent,
      ),
    ];
    return ListView(
      padding: EdgeInsets.all(24),
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final columns = constraints.maxWidth >= 1000
                ? 4
                : constraints.maxWidth >= 600
                ? 2
                : 1;
            final width = (constraints.maxWidth - (columns - 1) * 12) / columns;
            return Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                for (final metric in metrics)
                  SizedBox(
                    width: width,
                    child: _MetricCard(
                      label: metric.$1,
                      value: '${metric.$2}',
                      icon: metric.$3,
                      color: metric.$4,
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _AdministratorAccessSection extends StatelessWidget {
  const _AdministratorAccessSection({required this.user});

  final UserModel? user;

  static const _permissions = [
    ('Moderate job posts', Icons.work_outline_rounded),
    ('Manage job seeker and employer accounts', Icons.people_outline_rounded),
    ('Verify companies', Icons.verified_outlined),
    ('Manage job categories', Icons.category_outlined),
    ('Review reported jobs', Icons.flag_outlined),
    ('View platform reports and statistics', Icons.bar_chart_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    final administrator = user;
    if (administrator == null || administrator.role != 'admin') {
      return const _LoadError(
        message:
            'Administrator access requires an authenticated admin account.',
      );
    }

    return ListView(
      padding: EdgeInsets.all(24),
      children: [
        Text(
          tr('Administrator access'),
          style: Theme.of(
            context,
          ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
        ),
        SizedBox(height: 6),
        Text(
          tr(
            'This workspace is available to authenticated administrator accounts.',
          ),
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        SizedBox(height: 18),
        _Panel(
          title: 'Signed-in administrator',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: ProfileAvatar(
                  name: administrator.name,
                  imageUrl: administrator.avatarUrl,
                  backgroundColor: AppTheme.primary.withValues(alpha: 0.1),
                ),
                title: Text(administrator.name),
                subtitle: Text(administrator.email),
              ),
              Divider(),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  Chip(
                    avatar: Icon(Icons.admin_panel_settings_outlined, size: 18),
                    label: Text(administrator.role.toUpperCase()),
                  ),
                  Chip(
                    avatar: Icon(
                      administrator.isActive
                          ? Icons.check_circle_outline
                          : Icons.block_outlined,
                      size: 18,
                    ),
                    label: Text(
                      tr(
                        administrator.isActive ? 'Account active' : 'Suspended',
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        SizedBox(height: 14),
        _Panel(
          title: 'Available permissions',
          child: Column(
            children: [
              for (final permission in _permissions)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(permission.$2, color: AppTheme.primary),
                  title: Text(tr(permission.$1)),
                  trailing: Icon(
                    Icons.check_circle_rounded,
                    color: AppTheme.accent,
                  ),
                ),
            ],
          ),
        ),
        SizedBox(height: 14),
        _Panel(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.lock_outline_rounded, color: AppTheme.primary),
              SizedBox(width: 12),
              Expanded(
                child: Text(
                  tr(
                    'Permissions are enforced by the Laravel API. Administrator roles cannot be granted or changed from this screen.',
                  ),
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SearchBox extends StatelessWidget {
  const _SearchBox({
    required this.controller,
    required this.hint,
    required this.onChanged,
  });

  final TextEditingController controller;
  final String hint;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      onChanged: (_) => onChanged(),
      decoration: InputDecoration(
        prefixIcon: Icon(Icons.search_rounded),
        hintText: tr(hint),
        suffixIcon: controller.text.isEmpty
            ? null
            : IconButton(
                tooltip: tr('Clear search'),
                onPressed: () {
                  controller.clear();
                  onChanged();
                },
                icon: Icon(Icons.close_rounded),
              ),
      ),
    );
  }
}

class _Pagination extends StatelessWidget {
  const _Pagination({required this.page, required this.onPageChanged});

  final AdminPage<dynamic> page;
  final ValueChanged<int> onPageChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        IconButton(
          tooltip: tr('Previous page'),
          onPressed: page.currentPage > 1
              ? () => onPageChanged(page.currentPage - 1)
              : null,
          icon: Icon(Icons.chevron_left_rounded),
        ),
        Text(tr('Page ${page.currentPage} of ${page.lastPage}')),
        IconButton(
          tooltip: tr('Next page'),
          onPressed: page.hasMore
              ? () => onPageChanged(page.currentPage + 1)
              : null,
          icon: Icon(Icons.chevron_right_rounded),
        ),
      ],
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    this.onTap,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 1,
      shadowColor: Color(0x101D1D1F),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: EdgeInsets.all(18),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: color),
              ),
              SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      value,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontSize: 25,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.5,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      label,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Panel extends StatelessWidget {
  const _Panel({this.title, this.trailing, required this.child});

  final String? title;
  final Widget? trailing;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 1,
      shadowColor: Color(0x0C1D1D1F),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (title != null) ...[
              Row(
                children: [
                  Expanded(
                    child: Text(
                      tr(title!),
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  ?trailing,
                ],
              ),
              SizedBox(height: 12),
            ],
            child,
          ],
        ),
      ),
    );
  }
}

class _StatusBar extends StatelessWidget {
  const _StatusBar({
    required this.label,
    required this.count,
    required this.total,
    required this.color,
  });

  final String label;
  final int count;
  final int total;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final progress = total == 0 ? 0.0 : (count / total).clamp(0.0, 1.0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
              ),
            ),
            Text(
              tr('$count'),
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurface,
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        SizedBox(height: 9),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 7,
            color: color,
            backgroundColor: Theme.of(
              context,
            ).colorScheme.surfaceContainerHighest,
          ),
        ),
      ],
    );
  }
}

class _LatestJobRow extends StatelessWidget {
  const _LatestJobRow({required this.job});

  final JobModel job;

  @override
  Widget build(BuildContext context) {
    final companyName = job.company?.name ?? 'Employer';
    final initial = companyName.trim().isEmpty
        ? 'J'
        : companyName.trim()[0].toUpperCase();
    return Column(
      children: [
        Padding(
          padding: EdgeInsets.symmetric(vertical: 10),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppTheme.primary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  initial,
                  style: TextStyle(
                    color: AppTheme.primary,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      job.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      tr('$companyName · ${job.location}'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                        fontSize: 11.5,
                      ),
                    ),
                    if (job.salaryType != null ||
                        job.salaryMin != null ||
                        job.salaryMax != null ||
                        job.isSalaryNegotiable) ...[
                      SizedBox(height: 3),
                      Text(
                        tr(
                          Formatters.salaryRange(
                            min: job.salaryMin,
                            max: job.salaryMax,
                            salaryType: job.salaryType,
                            currency: job.salaryCurrency,
                            isNegotiable: job.isSalaryNegotiable,
                          ),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: AppTheme.primary,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              SizedBox(width: 10),
              _StatusPill(status: job.status),
            ],
          ),
        ),
        Divider(height: 1),
      ],
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final color = switch (status.toLowerCase()) {
      'published' || 'resolved' || 'active' => AppTheme.accent,
      'draft' || 'open' || 'pending' => AppTheme.gold,
      'rejected' || 'closed' || 'dismissed' || 'suspended' => Colors.redAccent,
      _ => Theme.of(context).colorScheme.onSurfaceVariant,
    };
    return DecoratedBox(
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Text(
          tr(
            status.isEmpty
                ? status
                : status[0].toUpperCase() + status.substring(1),
          ),
          style: TextStyle(
            fontSize: 12,
            color: color,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _AccountStatus extends StatelessWidget {
  const _AccountStatus({required this.isActive});

  final bool isActive;

  @override
  Widget build(BuildContext context) =>
      _StatusPill(status: isActive ? 'active' : 'suspended');
}

class _CompanyStatus extends StatelessWidget {
  const _CompanyStatus({required this.isVerified});

  final bool isVerified;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          isVerified ? Icons.verified_rounded : Icons.info_outline_rounded,
          size: 17,
          color: isVerified ? AppTheme.accent : AppTheme.gold,
        ),
        SizedBox(width: 5),
        Text(tr(isVerified ? 'Verified' : 'Not verified')),
      ],
    );
  }
}

class _InlineEmpty extends StatelessWidget {
  const _InlineEmpty({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 28, horizontal: 18),
        child: Center(
          child: Text(
            tr(message),
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.message, this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.cloud_off_outlined, size: 38, color: AppTheme.gold),
            SizedBox(height: 12),
            Text(tr(message), textAlign: TextAlign.center),
            if (onRetry != null) ...[
              SizedBox(height: 12),
              OutlinedButton(onPressed: onRetry, child: Text(tr('Try again'))),
            ],
          ],
        ),
      ),
    );
  }
}
