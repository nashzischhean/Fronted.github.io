import 'dart:async';

import 'package:flutter/material.dart';
import '../auth/login_screen.dart';
import 'package:job_finder_app/l10n/app_localizations.dart';

import '../../../core/config/api_config.dart';
import '../../../core/network/api_client.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/job_calendar.dart';
import '../../../data/models/job_model.dart';
import '../../../data/repositories/job_connect_repository.dart';
import '../../../state/app_scope.dart';
import '../../../state/app_state.dart';
import '../../widgets/empty_state_view.dart';
import '../../widgets/category_icon.dart';
import '../../widgets/job_card.dart';
import '../../widgets/language_switch.dart';
import '../account/account_screen.dart';
import '../admin/admin_dashboard_screen.dart';
import '../chats/chats_screen.dart';
import '../employer/employer_jobs_screen.dart';
import '../notifications/notifications_screen.dart';
import '../talent/talent_screen.dart';
import 'job_detail_screen.dart';

/// Home tab for searching, filtering, and browsing Cambodian job vacancies.
class HomeJobsScreen extends StatefulWidget {
  const HomeJobsScreen({super.key});

  @override
  State<HomeJobsScreen> createState() => _HomeJobsScreenState();
}

class _HomeJobsScreenState extends State<HomeJobsScreen> {
  final _searchController = TextEditingController();
  int _selectedTab = 0;
  bool _showLatest = false;
  bool _adminDataLoadStarted = false;
  bool _guestDataLoadStarted = false;
  Timer? _dateChange;

  @override
  void initState() {
    super.initState();
    _watchJobDates();
  }

  void _watchJobDates() {
    _dateChange = Timer(JobCalendar.untilTomorrow(), () {
      if (!mounted) return;
      _watchJobDates();
      final state = AppScope.of(context);
      // loadJobs notifies open detail screens too, even when offline.
      _loadJobs(state);
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final state = AppScope.of(context);
    if (state.isGuest && !_guestDataLoadStarted) {
      _guestDataLoadStarted = true;
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        try {
          await state.refreshAllData();
        } catch (_) {
          /* The feed can be retried. */
        }
      });
    }
    if (state.currentUser?.role.trim().toLowerCase() == 'admin' &&
        !_adminDataLoadStarted) {
      _adminDataLoadStarted = true;
      _selectedTab = 1;
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (!mounted) return;
        try {
          await AppScope.of(context).refreshAllData();
        } catch (error) {
          if (!mounted) return;
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(error.toString())));
        }
      });
    }
  }

  @override
  void dispose() {
    _dateChange?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openFilterSheet() async {
    final state = AppScope.of(context);
    var selectedLocation = state.filter.location;
    var selectedType = state.filter.jobType;
    var selectedLevel = state.filter.experienceLevel;
    final salaryController = TextEditingController(
      text: state.filter.salaryMin?.toString() ?? '',
    );
    final salaryMaxController = TextEditingController(
      text: state.filter.salaryMax?.toString() ?? '',
    );

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                20,
                20,
                MediaQuery.of(sheetContext).viewInsets.bottom + 20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Text(
                          tr('Filter Jobs'),
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Spacer(),
                        TextButton(
                          onPressed: () {
                            setModalState(() {
                              selectedLocation = null;
                              selectedType = null;
                              selectedLevel = null;
                              salaryController.clear();
                              salaryMaxController.clear();
                            });
                          },
                          child: Text(tr('Reset')),
                        ),
                      ],
                    ),
                    SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: selectedLocation,
                      decoration: InputDecoration(
                        labelText: tr('Province / City'),
                      ),
                      items: [
                        DropdownMenuItem<String>(
                          value: null,
                          child: Text(tr('All Cambodia')),
                        ),
                        ...ApiConfig.cambodiaLocations.map(
                          (loc) => DropdownMenuItem<String>(
                            value: loc,
                            child: Text(loc),
                          ),
                        ),
                      ],
                      onChanged: (v) =>
                          setModalState(() => selectedLocation = v),
                    ),
                    SizedBox(height: 14),
                    Text(
                      tr('Job Type'),
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: ApiConfig.jobTypeLabels.entries.map((entry) {
                        final isSelected = selectedType == entry.key;
                        return ChoiceChip(
                          label: Text(tr(entry.value)),
                          selected: isSelected,
                          onSelected: (selected) {
                            setModalState(() {
                              selectedType = selected ? entry.key : null;
                            });
                          },
                        );
                      }).toList(),
                    ),
                    SizedBox(height: 14),
                    Text(
                      tr('Experience Level'),
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: ApiConfig.experienceLevelLabels.entries.map((
                        entry,
                      ) {
                        final isSelected = selectedLevel == entry.key;
                        return ChoiceChip(
                          label: Text(tr(entry.value)),
                          selected: isSelected,
                          onSelected: (selected) {
                            setModalState(() {
                              selectedLevel = selected ? entry.key : null;
                            });
                          },
                        );
                      }).toList(),
                    ),
                    SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: salaryController,
                            keyboardType: TextInputType.number,
                            decoration: InputDecoration(
                              labelText: tr('Min salary (USD)'),
                              hintText: tr('e.g. 500'),
                              prefixIcon: Icon(Icons.attach_money),
                            ),
                          ),
                        ),
                        SizedBox(width: 12),
                        Expanded(
                          child: TextField(
                            controller: salaryMaxController,
                            keyboardType: TextInputType.number,
                            decoration: InputDecoration(
                              labelText: tr('Max salary (USD)'),
                              hintText: tr('e.g. 1000'),
                              prefixIcon: Icon(Icons.attach_money),
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 20),
                    FilledButton(
                      onPressed: () {
                        final minText = salaryController.text.trim();
                        final maxText = salaryMaxController.text.trim();
                        final minSalary = int.tryParse(
                          minText.replaceAll(',', ''),
                        );
                        final maxSalary = int.tryParse(
                          maxText.replaceAll(',', ''),
                        );
                        if ((minText.isNotEmpty && minSalary == null) ||
                            (maxText.isNotEmpty && maxSalary == null)) {
                          ScaffoldMessenger.of(sheetContext).showSnackBar(
                            SnackBar(
                              content: Text(tr('Enter a valid salary amount.')),
                            ),
                          );
                          return;
                        }
                        if (minSalary != null &&
                            maxSalary != null &&
                            maxSalary < minSalary) {
                          ScaffoldMessenger.of(sheetContext).showSnackBar(
                            SnackBar(
                              content: Text(
                                tr(
                                  'Maximum salary must be at least the minimum.',
                                ),
                              ),
                            ),
                          );
                          return;
                        }
                        Navigator.pop(sheetContext);
                        _loadJobs(
                          state,
                          JobFilterQuery(
                            keyword: _searchController.text,
                            categoryId: state.filter.categoryId,
                            location: selectedLocation,
                            jobType: selectedType,
                            experienceLevel: selectedLevel,
                            salaryMin: minSalary,
                            salaryMax: maxSalary,
                          ),
                        );
                      },
                      child: Text(tr('Apply Filters')),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
    salaryController.dispose();
    salaryMaxController.dispose();
  }

  Future<void> _loadJobs(AppState state, [JobFilterQuery? filter]) async {
    try {
      await state.loadJobs(filter);
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.friendlyMessage)));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr('Could not load jobs: $error'))),
      );
    }
  }

  Future<void> _toggleSave(AppState state, JobModel job) async {
    try {
      await state.toggleSaveJob(job);
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.friendlyMessage)));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr('Could not update saved jobs: $error'))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final unreadCount = state.unreadNotificationsCount;
    final isAdmin = state.currentUser?.role.trim().toLowerCase() == 'admin';
    final isEmployer =
        state.currentUser?.role.trim().toLowerCase() == 'employer';
    final pages = state.isGuest
        ? <Widget>[_buildJobsPage(context, state, unreadCount)]
        : isAdmin
        ? <Widget>[
            _buildJobsPage(context, state, unreadCount),
            AdminDashboardScreen(),
            TalentScreen(isVisible: _selectedTab == 2),
            ChatsScreen(),
            AccountScreen(
              onSelectTab: (index) => setState(() => _selectedTab = index),
            ),
          ]
        : isEmployer
        ? <Widget>[
            _buildJobsPage(context, state, unreadCount),
            TalentScreen(isVisible: _selectedTab == 1),
            EmployerJobsScreen(isVisible: _selectedTab == 2),
            ChatsScreen(),
            AccountScreen(
              onSelectTab: (index) => setState(() => _selectedTab = index),
            ),
          ]
        : <Widget>[
            _buildJobsPage(context, state, unreadCount),
            TalentScreen(isVisible: _selectedTab == 1),
            ChatsScreen(),
            AccountScreen(
              onSelectTab: (index) => setState(() => _selectedTab = index),
            ),
          ];

    return Scaffold(
      body: IndexedStack(
        index: _selectedTab,
        children: [
          for (final (index, page) in pages.indexed)
            TickerMode(enabled: index == _selectedTab, child: page),
        ],
      ),
      floatingActionButton: _selectedTab == 0 && isEmployer
          ? FloatingActionButton.extended(
              onPressed: () => setState(() => _selectedTab = 2),
              backgroundColor: AppTheme.primary,
              foregroundColor: Colors.white,
              icon: Icon(Icons.work_outline_rounded),
              label: Text(tr('Post Job')),
            )
          : null,
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      bottomNavigationBar: state.isGuest
          ? null
          : SafeArea(
              top: false,
              minimum: EdgeInsets.fromLTRB(18, 8, 18, 8),
              child: Container(
                height: 66,
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surface,
                  borderRadius: BorderRadius.circular(36),
                  border: Border.all(
                    color: Theme.of(context).colorScheme.outlineVariant,
                  ),
                ),
                child: Row(
                  children: [
                    if (isAdmin) ...[
                      _navigationItem(0, Icons.work_outline_rounded, 'Jobs'),
                      _navigationItem(
                        1,
                        Icons.admin_panel_settings_outlined,
                        'Admin',
                      ),
                      _navigationItem(
                        2,
                        Icons.people_outline_rounded,
                        'Talent',
                      ),
                      _navigationItem(
                        3,
                        Icons.chat_bubble_outline_rounded,
                        'Chats',
                      ),
                      _navigationItem(
                        4,
                        Icons.person_outline_rounded,
                        'Account',
                      ),
                    ] else if (isEmployer) ...[
                      _navigationItem(0, Icons.work_outline_rounded, 'Jobs'),
                      _navigationItem(
                        1,
                        Icons.people_outline_rounded,
                        'Talent',
                      ),
                      _navigationItem(
                        2,
                        Icons.business_center_outlined,
                        'My jobs',
                      ),
                      _navigationItem(
                        3,
                        Icons.chat_bubble_outline_rounded,
                        'Chats',
                      ),
                      _navigationItem(
                        4,
                        Icons.person_outline_rounded,
                        'Account',
                      ),
                    ] else ...[
                      _navigationItem(0, Icons.work_outline_rounded, 'Jobs'),
                      _navigationItem(
                        1,
                        Icons.people_outline_rounded,
                        'Talent',
                      ),
                      _navigationItem(
                        2,
                        Icons.chat_bubble_outline_rounded,
                        'Chats',
                      ),
                      _navigationItem(
                        3,
                        Icons.person_outline_rounded,
                        'Account',
                      ),
                    ],
                  ],
                ),
              ),
            ),
    );
  }

  Widget _navigationItem(
    int index,
    IconData icon,
    String label, {
    VoidCallback? onTap,
  }) {
    final selected = _selectedTab == index;
    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        label: label,
        child: InkWell(
          borderRadius: BorderRadius.circular(32),
          onTap: onTap ?? () => setState(() => _selectedTab = index),
          child: AnimatedContainer(
            duration: Duration(milliseconds: 180),
            margin: EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: selected
                  ? AppTheme.primary.withValues(alpha: 0.1)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(32),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Badge(
                  isLabelVisible:
                      label == 'Chats' &&
                      AppScope.of(context).unreadMessagesCount > 0,
                  label: Text('${AppScope.of(context).unreadMessagesCount}'),
                  child: Icon(
                    icon,
                    size: 21,
                    color: selected
                        ? AppTheme.primary
                        : Theme.of(context).colorScheme.onSurface,
                  ),
                ),
                SizedBox(height: 3),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: selected
                        ? AppTheme.primary
                        : Theme.of(context).colorScheme.onSurface,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildJobsPage(BuildContext context, AppState state, int unreadCount) {
    final jobs = state.jobs.where((job) => job.acceptsApplications).toList();
    if (_showLatest) {
      jobs.sort((a, b) {
        final byDay = (b.postedOn ?? DateTime(2000)).compareTo(
          a.postedOn ?? DateTime(2000),
        );
        return byDay != 0
            ? byDay
            : (b.createdAt ?? DateTime(2000)).compareTo(
                a.createdAt ?? DateTime(2000),
              );
      });
    }

    return RefreshIndicator(
      onRefresh: () => _loadJobs(state),
      child: SafeArea(
        top: false,
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(child: _buildHero(context, state, unreadCount)),
            if (state.currentUser?.role.trim().toLowerCase() == 'job_seeker')
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(16, 10, 16, 0),
                  child: Card(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () => AccountScreen.showResumeManager(context),
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 13,
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.notifications_active_outlined,
                              color: AppTheme.primary,
                            ),
                            SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                tr('A stronger CV brings better job chances'),
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            Text(
                              tr('Complete'),
                              style: TextStyle(
                                color: Theme.of(
                                  context,
                                ).colorScheme.onSurfaceVariant,
                                fontSize: 12,
                              ),
                            ),
                            SizedBox(width: 4),
                            Icon(Icons.chevron_right, size: 19),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            if (state.categories.isNotEmpty)
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 132,
                  child: ListView.separated(
                    padding: EdgeInsets.fromLTRB(16, 12, 16, 8),
                    scrollDirection: Axis.horizontal,
                    itemCount: state.categories.length,
                    separatorBuilder: (_, _) => SizedBox(width: 14),
                    itemBuilder: (context, index) {
                      final category = state.categories[index];
                      final isSelected = state.filter.categoryId == category.id;
                      return Semantics(
                        button: true,
                        selected: isSelected,
                        label: 'Filter jobs by ${category.name}',
                        child: InkWell(
                          onTap: () => _loadJobs(
                            state,
                            state.filter.copyWith(categoryId: category.id),
                          ),
                          borderRadius: BorderRadius.circular(14),
                          child: SizedBox(
                            width: 75,
                            child: Column(
                              children: [
                                Container(
                                  width: 52,
                                  height: 52,
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? AppTheme.primary.withValues(
                                            alpha: 0.18,
                                          )
                                        : AppTheme.primary.withValues(
                                            alpha: 0.12,
                                          ),
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color: isSelected
                                          ? AppTheme.primary
                                          : Colors.transparent,
                                    ),
                                  ),
                                  child: Icon(
                                    categoryIcon(category),
                                    color: AppTheme.primary,
                                    size: 27,
                                  ),
                                ),
                                SizedBox(height: 7),
                                Text(
                                  category.name,
                                  maxLines: 2,
                                  textAlign: TextAlign.center,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: isSelected
                                        ? AppTheme.primary
                                        : Theme.of(
                                            context,
                                          ).colorScheme.onSurfaceVariant,
                                    fontSize: 11,
                                    fontWeight: isSelected
                                        ? FontWeight.w700
                                        : FontWeight.w400,
                                    height: 1.15,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(16, 4, 16, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(
                      height: 38,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        children: [
                          ChoiceChip(
                            label: Text(tr('All jobs')),
                            selected: state.filter.categoryId == null,
                            onSelected: (_) => _loadJobs(
                              state,
                              state.filter.copyWith(clearCategory: true),
                            ),
                          ),
                          for (final category in state.categories)
                            Padding(
                              padding: EdgeInsets.only(left: 7),
                              child: ChoiceChip(
                                label: Text(category.name),
                                selected:
                                    state.filter.categoryId == category.id,
                                onSelected: (selected) => _loadJobs(
                                  state,
                                  selected
                                      ? state.filter.copyWith(
                                          categoryId: category.id,
                                        )
                                      : state.filter.copyWith(
                                          clearCategory: true,
                                        ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    SizedBox(height: 9),
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _FeedModeChip(
                              label: 'For you',
                              selected: !_showLatest,
                              onTap: () => setState(() => _showLatest = false),
                            ),
                            SizedBox(width: 7),
                            _FeedModeChip(
                              label: 'Latest',
                              selected: _showLatest,
                              onTap: () => setState(() => _showLatest = true),
                            ),
                          ],
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: TextButton.icon(
                                onPressed: _openFilterSheet,
                                icon: Icon(Icons.place_outlined, size: 17),
                                label: Text(
                                  tr(state.filter.location ?? 'Area'),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                            IconButton(
                              onPressed: _openFilterSheet,
                              tooltip: tr('Filter jobs'),
                              visualDensity: VisualDensity.compact,
                              icon: Icon(Icons.tune_rounded, size: 20),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            if (state.filter.hasActiveFilters)
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      Text(
                        tr('${state.jobs.length} matching jobs'),
                        style: TextStyle(
                          fontSize: 13,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                      Spacer(),
                      TextButton(
                        onPressed: () {
                          _searchController.clear();
                          _loadJobs(state, JobFilterQuery());
                        },
                        child: Text(tr('Clear filters')),
                      ),
                    ],
                  ),
                ),
              ),
            if (state.isLoadingJobs)
              SliverFillRemaining(
                child: Center(child: CircularProgressIndicator()),
              )
            else if (state.jobs.isEmpty)
              SliverFillRemaining(
                child: EmptyStateView(
                  icon: Icons.work_off_outlined,
                  title: 'No matching jobs found',
                  subtitle:
                      'Try another keyword, category, or province in Cambodia.',
                  actionLabel: 'Reset Filters',
                  onAction: () {
                    _searchController.clear();
                    _loadJobs(state, JobFilterQuery());
                  },
                ),
              )
            else
              SliverPadding(
                padding: EdgeInsets.fromLTRB(16, 0, 16, 20),
                sliver: SliverList.separated(
                  itemCount: jobs.length,
                  separatorBuilder: (_, _) => SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final job = jobs[index];
                    return JobCard(
                      job: job,
                      showSaveButton:
                          state.currentUser?.role.trim().toLowerCase() ==
                          'job_seeker',
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute<void>(
                            builder: (_) => JobDetailScreen(job: job),
                          ),
                        );
                      },
                      onToggleSave: () => _toggleSave(state, job),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildHero(BuildContext context, AppState state, int unreadCount) {
    return Container(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      padding: EdgeInsets.fromLTRB(
        18,
        MediaQuery.paddingOf(context).top + 10,
        18,
        14,
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  tr('JobConnect Cambodia'),
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
              ),
              LanguageSwitch(iconOnly: true),
              if (state.isGuest)
                TextButton(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => const LoginScreen(),
                    ),
                  ),
                  child: Text(tr('Sign In')),
                )
              else
                IconButton(
                  tooltip: tr('Notifications'),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                        builder: (_) => NotificationsScreen(),
                      ),
                    );
                  },
                  color: AppTheme.primary,
                  icon: Badge(
                    isLabelVisible: unreadCount > 0,
                    label: Text(tr('$unreadCount')),
                    child: Icon(Icons.notifications_none_rounded),
                  ),
                ),
            ],
          ),
          TextField(
            controller: _searchController,
            textInputAction: TextInputAction.search,
            onSubmitted: (value) =>
                _loadJobs(state, state.filter.copyWith(keyword: value)),
            decoration: InputDecoration(
              hintText: tr('Search jobs'),
              hintStyle: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
              prefixIcon: IconButton(
                tooltip: tr('Search jobs'),
                onPressed: () => _loadJobs(
                  state,
                  state.filter.copyWith(keyword: _searchController.text),
                ),
                icon: Icon(
                  Icons.search_rounded,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              suffixIcon: _searchController.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: tr('Clear search'),
                      onPressed: () {
                        _searchController.clear();
                        _loadJobs(state, state.filter.copyWith(keyword: ''));
                        setState(() {});
                      },
                      icon: Icon(Icons.close),
                    ),
              filled: true,
              fillColor: Theme.of(context).colorScheme.surface,
              contentPadding: EdgeInsets.symmetric(vertical: 8),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(30),
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(30),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(30),
                borderSide: BorderSide.none,
              ),
            ),
            onChanged: (_) => setState(() {}),
          ),
        ],
      ),
    );
  }
}

class _FeedModeChip extends StatelessWidget {
  const _FeedModeChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(tr(label)),
      selected: selected,
      onSelected: (_) => onTap(),
      selectedColor: AppTheme.primary,
      labelStyle: TextStyle(
        color: selected
            ? Colors.white
            : Theme.of(context).colorScheme.onSurfaceVariant,
        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
      ),
      side: BorderSide.none,
    );
  }
}
