import 'package:flutter/material.dart';
import '../auth/login_screen.dart';
import 'package:job_finder_app/l10n/app_localizations.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/job_model.dart';
import '../../../state/app_scope.dart';
import '../../widgets/job_share_button.dart';
import 'company_detail_screen.dart';

class JobDetailScreen extends StatefulWidget {
  const JobDetailScreen({super.key, required this.job});

  final JobModel job;

  @override
  State<JobDetailScreen> createState() => _JobDetailScreenState();
}

class _JobDetailScreenState extends State<JobDetailScreen> {
  late Future<JobModel> _detailFuture;

  @override
  void initState() {
    super.initState();
  }

  bool _didLoadDetail = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_didLoadDetail) {
      _didLoadDetail = true;
      _detailFuture = AppScope.of(context).getJobDetail(widget.job.id);
    }
  }

  Future<void> _apply(JobModel job) async {
    final state = AppScope.of(context);
    if (!state.isAuthenticated) {
      final signIn = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(tr('Sign in to apply')),
          content: Text(
            tr('Log in or create a job seeker account to apply for this job.'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: Text(tr('Cancel')),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: Text(tr('Sign In')),
            ),
          ],
        ),
      );
      if (signIn != true || !mounted) return;
      await Navigator.push(
        context,
        MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
      );
      if (!mounted ||
          state.currentUser?.role.trim().toLowerCase() != 'job_seeker') {
        return;
      }
    }
    try {
      await state.loadResumes();
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.friendlyMessage)));
      return;
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr('Could not load resumes: $error'))),
      );
      return;
    }
    if (!mounted) return;

    final resumes = state.resumes;
    if (resumes.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr('Upload a resume before applying.'))),
      );
      return;
    }

    final coverController = TextEditingController();
    var resumeId = resumes
        .firstWhere((resume) => resume.isDefault, orElse: () => resumes.first)
        .id;

    final submitted = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                20,
                20,
                MediaQuery.of(sheetContext).viewInsets.bottom + 20,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    tr('Apply for this position'),
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                  ),
                  SizedBox(height: 12),
                  DropdownButtonFormField<int>(
                    initialValue: resumeId,
                    decoration: InputDecoration(labelText: tr('Resume')),
                    items: resumes
                        .map(
                          (resume) => DropdownMenuItem<int>(
                            value: resume.id,
                            child: Text(resume.title),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      if (value != null) {
                        setSheetState(() => resumeId = value);
                      }
                    },
                  ),
                  SizedBox(height: 12),
                  TextField(
                    controller: coverController,
                    maxLines: 4,
                    decoration: InputDecoration(
                      labelText: tr('Cover letter (optional)'),
                    ),
                  ),
                  SizedBox(height: 16),
                  FilledButton(
                    onPressed: () => Navigator.pop(sheetContext, true),
                    child: Text(tr('Submit Application')),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
    final coverLetter = coverController.text.trim();
    coverController.dispose();

    if (!mounted || submitted != true) return;
    if (!job.acceptsApplications) {
      setState(() {
        _detailFuture = state.getJobDetail(job.id);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr('This job is not accepting applications.'))),
      );
      return;
    }
    try {
      await state.applyForJob(
        jobId: job.id,
        resumeId: resumeId,
        coverLetter: coverLetter,
      );
      if (!mounted) return;
      setState(() {
        _detailFuture = state.getJobDetail(job.id);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr('Application submitted successfully.'))),
      );
    } on ApiException catch (error) {
      if (!mounted) return;
      if (error.statusCode == 422) {
        setState(() {
          _detailFuture = state.getJobDetail(job.id);
        });
      }
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.friendlyMessage)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        title: Text(tr('Job detail')),
        actions: [
          FutureBuilder<JobModel>(
            future: _detailFuture,
            builder: (context, snapshot) {
              final job = snapshot.data ?? widget.job;
              return JobShareButton(job: job);
            },
          ),
        ],
      ),
      body: FutureBuilder<JobModel>(
        future: _detailFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Text(tr('Could not load job details: ${snapshot.error}')),
            );
          }
          final job = snapshot.data ?? widget.job;
          return ListView(
            padding: EdgeInsets.fromLTRB(16, 8, 16, 20),
            children: [
              Card(
                child: Padding(
                  padding: EdgeInsets.all(14),
                  child: Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: AppTheme.accent.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(11),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          (job.company?.name ?? 'E')[0].toUpperCase(),
                          style: TextStyle(
                            color: AppTheme.accent,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      SizedBox(width: 11),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              job.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 14,
                                height: 1.2,
                                fontWeight: FontWeight.w700,
                                color: Theme.of(context).colorScheme.onSurface,
                              ),
                            ),
                            SizedBox(height: 4),
                            Text(
                              job.company?.name ?? 'Employer',
                              style: TextStyle(
                                fontSize: 12.5,
                                color: Theme.of(
                                  context,
                                ).colorScheme.onSurfaceVariant,
                              ),
                            ),
                            SizedBox(height: 8),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: [
                                _DetailPill(
                                  tr(Formatters.jobType(job.jobType)),
                                ),
                                _DetailPill(job.location),
                                if (job.salaryType != null ||
                                    job.salaryMin != null ||
                                    job.salaryMax != null ||
                                    job.isSalaryNegotiable)
                                  _DetailPill(
                                    tr(
                                      Formatters.salaryRange(
                                        min: job.salaryMin,
                                        max: job.salaryMax,
                                        salaryType: job.salaryType,
                                        currency: job.salaryCurrency,
                                        isNegotiable: job.isSalaryNegotiable,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(height: 16),
              Row(
                children: [
                  for (var index = 0; index < 3; index++)
                    Expanded(
                      child: InkWell(
                        onTap: () => setState(() => _selectedTab = index),
                        child: Container(
                          padding: EdgeInsets.symmetric(vertical: 11),
                          decoration: BoxDecoration(
                            border: Border(
                              bottom: BorderSide(
                                color: _selectedTab == index
                                    ? AppTheme.primary
                                    : Colors.transparent,
                                width: 2,
                              ),
                            ),
                          ),
                          child: Text(
                            tr(['Overview', 'Description', 'Company'][index]),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: _selectedTab == index
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: _selectedTab == index
                                  ? Theme.of(context).colorScheme.onSurface
                                  : Theme.of(
                                      context,
                                    ).colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              SizedBox(height: 16),
              if (_selectedTab == 0) ...[
                if (job.postedOn != null || job.deadline != null) ...[
                  Wrap(
                    spacing: 16,
                    runSpacing: 8,
                    children: [
                      if (job.postedOn != null)
                        Text(
                          "${tr('Posting date')} · ${Formatters.shortDate(job.postedOn)}",
                        ),
                      if (job.deadline != null)
                        Text(
                          "${tr('Expiration date')} · ${Formatters.shortDate(job.deadline)}",
                          style: TextStyle(
                            color: job.listingStatus == 'expired'
                                ? Colors.redAccent
                                : AppTheme.primary,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                ],
                Text(
                  job.description,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    height: 1.55,
                    fontSize: 13.5,
                  ),
                ),
                if (job.responsibilities != null) ...[
                  SizedBox(height: 20),
                  const _SectionTitle('What you’ll do'),
                  SizedBox(height: 10),
                  _BulletText(job.responsibilities!),
                ],
                if (job.requirements != null) ...[
                  SizedBox(height: 20),
                  const _SectionTitle('What we’re looking for'),
                  SizedBox(height: 10),
                  _BulletText(job.requirements!),
                ],
              ] else if (_selectedTab == 1) ...[
                const _SectionTitle('Job description'),
                SizedBox(height: 8),
                Text(
                  job.description,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    height: 1.55,
                    fontSize: 13.5,
                  ),
                ),
                if (job.requirements != null) ...[
                  SizedBox(height: 20),
                  const _SectionTitle('Requirements'),
                  SizedBox(height: 8),
                  _BulletText(job.requirements!),
                ],
                if (job.responsibilities != null) ...[
                  SizedBox(height: 20),
                  const _SectionTitle('Responsibilities'),
                  SizedBox(height: 8),
                  _BulletText(job.responsibilities!),
                ],
              ] else if (job.company != null) ...[
                Card(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                        builder: (_) =>
                            CompanyDetailScreen(company: job.company!),
                      ),
                    ),
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            job.company!.name,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          if (job.company!.industry != null) ...[
                            SizedBox(height: 4),
                            Text(
                              job.company!.industry!,
                              style: TextStyle(
                                color: Theme.of(
                                  context,
                                ).colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                          if (job.company!.description != null) ...[
                            SizedBox(height: 12),
                            Text(
                              job.company!.description!,
                              style: TextStyle(
                                color: Theme.of(
                                  context,
                                ).colorScheme.onSurfaceVariant,
                                height: 1.5,
                              ),
                            ),
                          ],
                          SizedBox(height: 12),
                          Row(
                            children: [
                              Text(
                                tr('View company'),
                                style: TextStyle(
                                  color: AppTheme.primary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              SizedBox(width: 4),
                              Icon(
                                Icons.arrow_forward,
                                size: 16,
                                color: AppTheme.primary,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ] else
                Text(
                  tr('Company information is not available yet.'),
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
            ],
          );
        },
      ),
      bottomNavigationBar: FutureBuilder<JobModel>(
        future: _detailFuture,
        builder: (context, snapshot) {
          final job = snapshot.data ?? widget.job;
          if (snapshot.hasError ||
              snapshot.connectionState != ConnectionState.done) {
            return const SizedBox.shrink();
          }
          if (state.isAuthenticated &&
              state.currentUser?.role.trim().toLowerCase() != 'job_seeker') {
            return SafeArea(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  tr(
                    'Job seeker accounts can save and apply for this position.',
                  ),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            );
          }
          return SafeArea(
            child: Container(
              padding: EdgeInsets.fromLTRB(16, 10, 16, 10),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Color(0x12000000),
                    blurRadius: 12,
                    offset: Offset(0, -3),
                  ),
                ],
              ),
              child: Row(
                children: [
                  if (state.isAuthenticated &&
                      (job.isSaved || job.acceptsApplications))
                    IconButton.filledTonal(
                      tooltip: tr(job.isSaved ? 'Remove bookmark' : 'Save job'),
                      onPressed: () async {
                        try {
                          final saved = await state.toggleSaveJob(job);
                          if (!context.mounted) return;
                          setState(() {
                            _detailFuture = Future.value(
                              job.copyWith(isSaved: saved),
                            );
                          });
                        } on ApiException catch (error) {
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(error.friendlyMessage)),
                          );
                        } catch (error) {
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                tr('Could not save this job: $error'),
                              ),
                            ),
                          );
                        }
                      },
                      icon: Icon(
                        job.isSaved ? Icons.bookmark : Icons.bookmark_border,
                      ),
                    ),
                  SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed:
                          state.isBusy ||
                              job.hasApplied ||
                              !job.acceptsApplications
                          ? null
                          : () => _apply(job),
                      child: Text(
                        tr(switch (job.listingStatus) {
                          'expired' => 'Expired',
                          'scheduled' => 'Scheduled',
                          'published' =>
                            job.hasApplied ? 'Already applied' : 'Apply now',
                          _ => 'Closed',
                        }),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  int _selectedTab = 0;
}

class _DetailPill extends StatelessWidget {
  const _DetailPill(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Color(0xFFF3F5F8),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: Theme.of(context).colorScheme.onSurfaceVariant,
          fontSize: 10.5,
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: TextStyle(
        color: Theme.of(context).colorScheme.onSurface,
        fontWeight: FontWeight.w700,
        fontSize: 15,
      ),
    );
  }
}

class _BulletText extends StatelessWidget {
  const _BulletText(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final lines = text
        .split('\n')
        .map((line) => line.replaceFirst(RegExp(r'^[•\-\s]+'), '').trim())
        .where((line) => line.isNotEmpty);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final line in lines)
          Padding(
            padding: EdgeInsets.only(bottom: 9),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: EdgeInsets.only(top: 7),
                  child: Icon(
                    Icons.circle,
                    size: 5,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                SizedBox(width: 9),
                Expanded(
                  child: Text(
                    line,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                      height: 1.45,
                      fontSize: 13.5,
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
