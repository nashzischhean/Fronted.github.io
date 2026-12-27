import 'package:flutter/material.dart';
import 'package:job_finder_app/l10n/app_localizations.dart';

import '../../../core/config/api_config.dart';
import '../../../core/network/api_client.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/job_calendar.dart';
import '../../../data/models/company_model.dart';
import '../../../data/models/job_model.dart';
import '../../../state/app_scope.dart';
import '../../../state/app_state.dart';
import '../../widgets/status_badge.dart';
import 'applicants_screen.dart';

/// Lists and manages job posts belonging to the signed-in employer.
class EmployerJobsScreen extends StatefulWidget {
  const EmployerJobsScreen({super.key, this.isVisible = true});

  final bool isVisible;

  @override
  State<EmployerJobsScreen> createState() => _EmployerJobsScreenState();
}

class _EmployerJobsScreenState extends State<EmployerJobsScreen> {
  late Future<List<JobModel>> _jobsFuture;
  bool _loading = false;
  bool _didLoad = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_didLoad && widget.isVisible) {
      _didLoad = true;
      _jobsFuture = AppScope.of(context).employerRepository.fetchJobs();
    }
  }

  @override
  void didUpdateWidget(EmployerJobsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isVisible && !oldWidget.isVisible) {
      _didLoad = true;
      _jobsFuture = AppScope.of(context).employerRepository.fetchJobs();
    }
  }

  Future<void> _reload() async {
    final next = AppScope.of(context).employerRepository.fetchJobs();
    setState(() {
      _jobsFuture = next;
    });
    try {
      await next;
    } catch (_) {
      // FutureBuilder renders the inline retry state.
    }
  }

  Future<void> _createJob() async {
    final state = AppScope.of(context);
    if (state.categories.isEmpty) {
      try {
        await state.loadCategories();
      } on ApiException catch (error) {
        if (!mounted) return;
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.friendlyMessage)));
        return;
      }
      if (!mounted) return;
      if (state.categories.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(tr('No active job categories are available.')),
          ),
        );
        return;
      }
    }
    final fields = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => _EmployerJobForm(categories: state.categories),
    );
    if (fields == null || !mounted) return;

    setState(() => _loading = true);
    try {
      await state.employerRepository.createJob(fields);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr('Job post submitted for review.'))),
      );
      await _reload();
      await _refreshSharedData(state);
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.friendlyMessage)));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr('Could not create job post: $error'))),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _editJob(JobModel job) async {
    final state = AppScope.of(context);
    if (state.categories.isEmpty) {
      try {
        await state.loadCategories();
      } on ApiException catch (error) {
        if (!mounted) return;
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.friendlyMessage)));
        return;
      }
      if (!mounted) return;
      if (state.categories.isEmpty && job.category == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(tr('No active job categories are available.')),
          ),
        );
        return;
      }
    }

    final fields = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) =>
          _EmployerJobForm(categories: state.categories, initialJob: job),
    );
    if (fields == null || !mounted) return;

    setState(() => _loading = true);
    try {
      await state.employerRepository.updateJob(job.id, fields);
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(tr('Job post updated.'))));
      await _reload();
      await _refreshSharedData(state);
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.friendlyMessage)));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr('Could not update job: $error'))),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _setStatus(JobModel job, String status) async {
    final state = AppScope.of(context);
    setState(() => _loading = true);
    try {
      final newStatus = await state.employerRepository.updateJobStatus(
        job.id,
        status,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr('Job status changed to $newStatus.'))),
      );
      await _reload();
      await _refreshSharedData(state);
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.friendlyMessage)));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr('Could not update job: $error'))),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _deleteJob(JobModel job) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr('Delete job post?')),
        content: Text(tr('Delete “${job.title}”? This cannot be undone.')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(tr('Cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(tr('Delete')),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final state = AppScope.of(context);
    setState(() => _loading = true);
    try {
      await state.employerRepository.deleteJob(job.id);
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(tr('Job post deleted.'))));
      await _reload();
      await _refreshSharedData(state);
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.friendlyMessage)));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr('Could not delete job: $error'))),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _refreshSharedData(AppState state) async {
    try {
      await state.refreshAllData();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            tr(
              'The change was saved, but public data could not refresh: $error',
            ),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_didLoad) return const SizedBox.shrink();
    return Scaffold(
      appBar: AppBar(title: Text(tr('My job posts'))),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _loading ? null : _createJob,
        icon: Icon(Icons.add_rounded),
        label: Text(tr('Create job')),
      ),
      body: Column(
        children: [
          if (_loading) LinearProgressIndicator(minHeight: 2),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _reload,
              child: FutureBuilder<List<JobModel>>(
                future: _jobsFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    final error = snapshot.error;
                    final message = error is ApiException
                        ? error.friendlyMessage
                        : 'Could not load job posts: $error';
                    return ListView(
                      padding: EdgeInsets.all(24),
                      children: [
                        SizedBox(height: 100),
                        Center(
                          child: Text(tr(message), textAlign: TextAlign.center),
                        ),
                        SizedBox(height: 12),
                        Center(
                          child: OutlinedButton.icon(
                            onPressed: _reload,
                            icon: Icon(Icons.refresh),
                            label: Text(tr('Try again')),
                          ),
                        ),
                      ],
                    );
                  }
                  final jobs = snapshot.data ?? const <JobModel>[];
                  if (jobs.isEmpty) {
                    return ListView(
                      padding: EdgeInsets.all(24),
                      children: [
                        SizedBox(height: 100),
                        Icon(
                          Icons.work_outline,
                          size: 42,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                        SizedBox(height: 14),
                        Center(
                          child: Text(tr('You have not posted any jobs yet.')),
                        ),
                        SizedBox(height: 8),
                        Center(
                          child: Text(
                            tr(
                              'Create a job post to start receiving applications.',
                            ),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Theme.of(
                                context,
                              ).colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ],
                    );
                  }
                  return ListView.separated(
                    padding: EdgeInsets.fromLTRB(16, 16, 16, 96),
                    itemCount: jobs.length,
                    separatorBuilder: (_, _) => SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final job = jobs[index];
                      final status = job.listingStatus;
                      return Card(
                        child: ListTile(
                          title: Text(
                            job.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: Padding(
                            padding: EdgeInsets.only(top: 6),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Wrap(
                                  spacing: 8,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    StatusBadge(
                                      label: status.isEmpty
                                          ? status
                                          : status[0].toUpperCase() +
                                                status.substring(1),
                                      color: switch (status) {
                                        'published' => AppTheme.accent,
                                        'scheduled' => AppTheme.primary,
                                        'expired' ||
                                        'rejected' => Colors.redAccent,
                                        _ => AppTheme.gold,
                                      },
                                    ),
                                    Text(
                                      '${job.location} · ${tr(ApiConfig.jobTypeLabels[job.jobType] ?? job.jobType)}',
                                    ),
                                  ],
                                ),
                                if (job.salaryType != null ||
                                    job.salaryMin != null ||
                                    job.salaryMax != null ||
                                    job.isSalaryNegotiable) ...[
                                  SizedBox(height: 6),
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
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.onSurface,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                                if (job.postedOn != null ||
                                    job.deadline != null) ...[
                                  const SizedBox(height: 6),
                                  Text(
                                    [
                                      if (job.postedOn != null)
                                        Formatters.shortDate(job.postedOn),
                                      tr(Formatters.shortDate(job.deadline)),
                                    ].join(' – '),
                                  ),
                                ],
                                TextButton.icon(
                                  style: TextButton.styleFrom(
                                    padding: EdgeInsets.zero,
                                  ),
                                  icon: const Icon(
                                    Icons.people_outline,
                                    size: 18,
                                  ),
                                  label: Text(
                                    "${tr('Applicants')} (${job.applicationsCount})",
                                  ),
                                  onPressed: () => Navigator.push(
                                    context,
                                    MaterialPageRoute<void>(
                                      builder: (_) =>
                                          ApplicantsScreen(job: job),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          trailing: PopupMenuButton<String>(
                            tooltip: tr('Job post actions'),
                            onSelected: (value) {
                              if (value == 'edit') {
                                _editJob(job);
                              } else if (value == 'delete') {
                                _deleteJob(job);
                              } else {
                                _setStatus(job, value);
                              }
                            },
                            itemBuilder: (_) => [
                              PopupMenuItem(
                                value: 'edit',
                                child: Text(tr('Edit job post')),
                              ),
                              for (final status in const [
                                'draft',
                                'published',
                                'closed',
                              ])
                                if (status != job.listingStatus &&
                                    !([
                                          'rejected',
                                          'scheduled',
                                          'expired',
                                        ].contains(job.listingStatus) &&
                                        status == 'published'))
                                  PopupMenuItem(
                                    value: status,
                                    child: Text(
                                      tr('Set ${status.replaceAll('_', ' ')}'),
                                    ),
                                  ),
                              PopupMenuDivider(),
                              PopupMenuItem(
                                value: 'delete',
                                child: Text(tr('Delete job post')),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmployerJobForm extends StatefulWidget {
  const _EmployerJobForm({required this.categories, this.initialJob});

  final List<CategoryModel> categories;
  final JobModel? initialJob;

  @override
  State<_EmployerJobForm> createState() => _EmployerJobFormState();
}

class _EmployerJobFormState extends State<_EmployerJobForm> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _description = TextEditingController();
  final _requirements = TextEditingController();
  final _salaryMin = TextEditingController();
  final _salaryMax = TextEditingController();
  int? _categoryId;
  String _location = 'Phnom Penh';
  String _jobType = 'full_time';
  String _experience = 'junior';
  String _salaryType = 'range';
  String _currency = 'USD';
  late DateTime _postingDate;
  DateTime? _deadline;

  @override
  void initState() {
    super.initState();
    final job = widget.initialJob;
    _deadline = job?.deadline;
    _postingDate = job?.postedOn ?? JobCalendar.day();
    if (_deadline?.isBefore(_postingDate) ?? false) _postingDate = _deadline!;
    if (job == null) return;
    _title.text = job.title;
    _description.text = job.description;
    _requirements.text = job.requirements ?? '';
    _categoryId = job.categoryId;
    _location = job.location;
    _jobType = job.jobType;
    _experience = job.experienceLevel;
    _salaryType =
        job.salaryType ??
        (job.salaryMin == null && job.salaryMax == null
            ? 'competitive'
            : job.salaryMin == job.salaryMax
            ? 'fixed'
            : 'range');
    _salaryMin.text = job.salaryMin?.toString() ?? '';
    _salaryMax.text = job.salaryMax?.toString() ?? '';
    _currency = job.salaryCurrency;
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _requirements.dispose();
    _salaryMin.dispose();
    _salaryMax.dispose();
    super.dispose();
  }

  Future<void> _pickDate({required bool expiration}) async {
    final today = JobCalendar.day();
    final earliest = expiration ? _postingDate : DateTime(1900);
    final initial = expiration ? (_deadline ?? today) : _postingDate;
    final date = await showDatePicker(
      context: context,
      helpText: tr(expiration ? 'Expiration date' : 'Posting date'),
      currentDate: today,
      initialDate: initial.isBefore(earliest) ? earliest : initial,
      firstDate: earliest,
      lastDate: DateTime(2100, 12, 31),
    );
    if (!mounted || date == null) return;
    setState(() {
      if (expiration) {
        _deadline = date;
      } else {
        _postingDate = date;
        if (_deadline?.isBefore(date) ?? false) _deadline = null;
      }
    });
  }

  Widget _dateField({required bool expiration}) {
    final date = expiration ? _deadline : _postingDate;
    return TextFormField(
      key: ValueKey((expiration, date)),
      readOnly: true,
      initialValue: date == null ? '' : Formatters.shortDate(date),
      decoration: InputDecoration(
        labelText: tr(expiration ? 'Expiration date' : 'Posting date'),
        suffixIcon: const Icon(Icons.calendar_month_outlined),
        errorMaxLines: 2,
      ),
      onTap: () => _pickDate(expiration: expiration),
      validator: (_) {
        final original = widget.initialJob;
        if (expiration &&
            _deadline == null &&
            (original == null ||
                original.deadline != null ||
                _postingDate != original.postedOn)) {
          return tr('Choose an expiration date.');
        }
        return null;
      },
    );
  }

  int? _parseAmount(String value) =>
      int.tryParse(value.trim().replaceAll(',', ''));

  String? _validateAmount(String? value) {
    final amount = value?.trim() ?? '';
    if (amount.isEmpty) return tr('Enter a salary amount.');
    if (_parseAmount(amount) == null || _parseAmount(amount)! < 0) {
      return tr('Enter a valid salary amount.');
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final categories = [...widget.categories];
    final existingCategory = widget.initialJob?.category;
    if (existingCategory != null &&
        !categories.any((category) => category.id == existingCategory.id)) {
      categories.insert(0, existingCategory);
    }

    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        18,
        20,
        MediaQuery.viewInsetsOf(context).bottom + 18,
      ),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                tr(
                  widget.initialJob == null
                      ? 'Create job post'
                      : 'Edit job post',
                ),
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
              ),
              SizedBox(height: 16),
              TextFormField(
                controller: _title,
                maxLength: 255,
                decoration: InputDecoration(labelText: tr('Job title')),
                validator: (value) => value == null || value.trim().isEmpty
                    ? tr('Enter a job title.')
                    : null,
              ),
              SizedBox(height: 10),
              DropdownButtonFormField<int>(
                isExpanded: true,
                initialValue: _categoryId,
                decoration: InputDecoration(labelText: tr('Category')),
                items: [
                  for (final category in categories)
                    DropdownMenuItem<int>(
                      value: category.id,
                      child: Text(
                        category.name,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: (value) => setState(() => _categoryId = value),
                validator: (value) =>
                    value == null ? tr('Choose a category.') : null,
              ),
              SizedBox(height: 10),
              _dateField(expiration: false),
              const SizedBox(height: 10),
              _dateField(expiration: true),
              const SizedBox(height: 6),
              Text(
                tr(
                  'Applications close at the end of the expiration date in Cambodia.',
                ),
                style: TextStyle(
                  fontSize: 12,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _location,
                decoration: InputDecoration(labelText: tr('Location')),
                items: [
                  for (final place in ApiConfig.cambodiaLocations)
                    DropdownMenuItem(value: place, child: Text(place)),
                ],
                onChanged: (value) =>
                    setState(() => _location = value ?? _location),
              ),
              SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: _jobType,
                decoration: InputDecoration(labelText: tr('Job type')),
                items: [
                  for (final item in ApiConfig.jobTypeLabels.entries)
                    DropdownMenuItem(
                      value: item.key,
                      child: Text(tr(item.value)),
                    ),
                ],
                onChanged: (value) =>
                    setState(() => _jobType = value ?? _jobType),
              ),
              SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: _experience,
                decoration: InputDecoration(labelText: tr('Experience level')),
                items: [
                  for (final item in ApiConfig.experienceLevelLabels.entries)
                    DropdownMenuItem(
                      value: item.key,
                      child: Text(tr(item.value)),
                    ),
                ],
                onChanged: (value) =>
                    setState(() => _experience = value ?? _experience),
              ),
              SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: _salaryType,
                decoration: InputDecoration(labelText: tr('Salary type')),
                items: [
                  DropdownMenuItem(
                    value: 'fixed',
                    child: Text(tr('Fixed salary')),
                  ),
                  DropdownMenuItem(
                    value: 'range',
                    child: Text(tr('Salary range')),
                  ),
                  DropdownMenuItem(
                    value: 'negotiable',
                    child: Text(tr('Negotiable')),
                  ),
                  DropdownMenuItem(
                    value: 'competitive',
                    child: Text(tr('Competitive')),
                  ),
                ],
                onChanged: (value) => setState(() {
                  _salaryType = value ?? _salaryType;
                  if (_salaryType == 'negotiable' ||
                      _salaryType == 'competitive') {
                    _salaryMin.clear();
                    _salaryMax.clear();
                  } else if (_salaryType == 'fixed' &&
                      _salaryMin.text.isEmpty &&
                      _salaryMax.text.isNotEmpty) {
                    _salaryMin.text = _salaryMax.text;
                  }
                }),
              ),
              if (_salaryType == 'fixed') ...[
                SizedBox(height: 10),
                TextFormField(
                  controller: _salaryMin,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: tr('Monthly salary'),
                    hintText: '600',
                    prefixIcon: Icon(Icons.payments_outlined),
                  ),
                  validator: _validateAmount,
                ),
              ] else if (_salaryType == 'range') ...[
                SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _salaryMin,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: tr('Minimum salary'),
                          hintText: '600',
                          prefixIcon: Icon(Icons.payments_outlined),
                        ),
                        validator: _validateAmount,
                      ),
                    ),
                    SizedBox(width: 10),
                    Expanded(
                      child: TextFormField(
                        controller: _salaryMax,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: tr('Maximum salary'),
                          hintText: '700',
                          prefixIcon: Icon(Icons.payments_outlined),
                        ),
                        validator: (value) {
                          final error = _validateAmount(value);
                          if (error != null) return error;
                          final min = _parseAmount(_salaryMin.text);
                          final max = _parseAmount(value ?? '');
                          if (min != null && max != null && max < min) {
                            return tr(
                              'Maximum salary must be at least the minimum.',
                            );
                          }
                          return null;
                        },
                      ),
                    ),
                  ],
                ),
              ],
              if (_salaryType == 'fixed' || _salaryType == 'range') ...[
                SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: _currency,
                  decoration: InputDecoration(labelText: tr('Currency')),
                  items: const [
                    DropdownMenuItem(value: 'USD', child: Text('USD (\$)')),
                    DropdownMenuItem(value: 'KHR', child: Text('KHR (៛)')),
                  ],
                  onChanged: (value) =>
                      setState(() => _currency = value ?? _currency),
                ),
              ] else ...[
                SizedBox(height: 8),
                Text(
                  tr(
                    _salaryType == 'negotiable'
                        ? 'Based on experience and qualifications'
                        : 'Based on market rates',
                  ),
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
              SizedBox(height: 10),
              TextFormField(
                controller: _description,
                minLines: 3,
                maxLines: 5,
                maxLength: 10000,
                decoration: InputDecoration(labelText: tr('Description')),
                validator: (value) => value == null || value.trim().isEmpty
                    ? tr('Add a job description.')
                    : null,
              ),
              SizedBox(height: 10),
              TextField(
                controller: _requirements,
                minLines: 2,
                maxLines: 4,
                maxLength: 10000,
                decoration: InputDecoration(
                  labelText: tr('Requirements (optional)'),
                ),
              ),
              SizedBox(height: 14),
              FilledButton.icon(
                onPressed: () {
                  if (!_formKey.currentState!.validate()) return;
                  final min = _salaryType == 'fixed'
                      ? _parseAmount(_salaryMin.text)
                      : _salaryType == 'range'
                      ? _parseAmount(_salaryMin.text)
                      : null;
                  final max = _salaryType == 'fixed'
                      ? min
                      : _salaryType == 'range'
                      ? _parseAmount(_salaryMax.text)
                      : null;
                  Navigator.pop(context, <String, dynamic>{
                    if (widget.initialJob == null) 'status': 'draft',
                    if (_deadline != null) ...{
                      'posting_date': JobCalendar.apiDate(_postingDate),
                      'deadline': JobCalendar.apiDate(_deadline!),
                    },
                    'title': _title.text.trim(),
                    'category_id': _categoryId,
                    'location': _location,
                    'job_type': _jobType,
                    'experience_level': _experience,
                    'salary_type': _salaryType,
                    'salary_min': min,
                    'salary_max': max,
                    'currency': _currency,
                    'description': _description.text.trim(),
                    'requirements': _requirements.text.trim(),
                  });
                },
                icon: Icon(Icons.send_outlined),
                label: Text(
                  tr(
                    widget.initialJob == null
                        ? 'Submit for review'
                        : 'Save changes',
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
