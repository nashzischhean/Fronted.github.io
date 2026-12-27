import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/application_model.dart';
import '../../../data/models/job_model.dart';
import '../../../data/models/resume_model.dart';
import '../../../l10n/app_localizations.dart';
import '../../../state/app_scope.dart';
import '../../widgets/profile_avatar.dart';
import '../../widgets/status_badge.dart';
import '../account/resume_preview_screen.dart';
import '../chats/chats_screen.dart';

Future<void> _startApplicantChat(
  BuildContext context,
  ApplicationModel application,
) async {
  final applicant = application.applicant;
  if (applicant == null) return;
  try {
    final conversation = await AppScope.of(
      context,
    ).startApplicantConversation(application.id, applicant);
    if (!context.mounted) return;
    await ChatsScreen.openConversation(context, conversation.peerUser);
  } catch (error) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          error is ApiException
              ? error.friendlyMessage
              : tr('Could not start chat.'),
        ),
      ),
    );
  }
}

/// Company-wide from Account, or scoped to a vacancy from My job posts.
class ApplicantsScreen extends StatefulWidget {
  const ApplicantsScreen({super.key, this.job});

  final JobModel? job;

  @override
  State<ApplicantsScreen> createState() => _ApplicantsScreenState();
}

class _ApplicantsScreenState extends State<ApplicantsScreen> {
  final _applications = <int, ApplicationModel>{};
  int? _nextPage = 1;
  int? _total;
  bool _loading = false;
  String? _error;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_total == null && _error == null && !_loading) _load();
  }

  Future<void> _load({bool refresh = false}) async {
    if (_loading) return;
    final page = refresh ? 1 : _nextPage;
    if (page == null) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await AppScope.of(
        context,
      ).employerRepository.fetchApplicants(jobId: widget.job?.id, page: page);
      if (!mounted) return;
      if (refresh) _applications.clear();
      for (final item in result.items) {
        _applications[item.id] = item;
      }
      _nextPage = result.nextPage;
      _total = result.total;
    } catch (error) {
      if (!mounted) return;
      _error = error is ApiException
          ? error.friendlyMessage
          : tr('Could not load applicants.');
      _nextPage = page;
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = _applications.values.toList();
    return Scaffold(
      appBar: AppBar(
        title: Text(
          _total == null ? tr('Applicants') : "${tr('Applicants')} ($_total)",
        ),
        actions: [
          IconButton(
            tooltip: tr('Refresh'),
            icon: const Icon(Icons.refresh),
            onPressed: _loading ? null : () => _load(refresh: true),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => _load(refresh: true),
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
                child: Text(
                  widget.job?.title ?? tr('All job posts'),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              sliver: SliverList.builder(
                itemCount: items.length,
                itemBuilder: (context, index) {
                  final item = items[index];
                  final name = item.applicant?.name ?? tr('Job seeker');
                  return Card(
                    margin: const EdgeInsets.symmetric(vertical: 5),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 6,
                          ),
                          leading: ProfileAvatar(
                            name: name,
                            imageUrl: item.applicant?.avatarUrl,
                          ),
                          title: Text(
                            name,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(item.job?.title ?? tr('Job application')),
                              const SizedBox(height: 6),
                              Wrap(
                                spacing: 8,
                                runSpacing: 4,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  StatusBadge.application(item.status),
                                  if (item.createdAt != null)
                                    Text(
                                      Formatters.shortDate(
                                        item.createdAt!.toLocal(),
                                      ),
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Theme.of(
                                          context,
                                        ).colorScheme.onSurfaceVariant,
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute<void>(
                              builder: (_) =>
                                  ApplicationDetailsScreen(application: item),
                            ),
                          ),
                        ),
                        if (item.applicant != null)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
                            child: OutlinedButton.icon(
                              onPressed: () =>
                                  _startApplicantChat(context, item),
                              icon: const Icon(
                                Icons.chat_bubble_outline,
                                size: 18,
                              ),
                              label: Text(tr('Start Chat')),
                            ),
                          ),
                      ],
                    ),
                  );
                },
              ),
            ),
            SliverToBoxAdapter(
              child: SafeArea(
                top: false,
                minimum: const EdgeInsets.all(20),
                child: Center(
                  child: _loading
                      ? const CircularProgressIndicator()
                      : _error != null
                      ? Column(
                          children: [
                            Text(_error!, textAlign: TextAlign.center),
                            TextButton(
                              onPressed: () => _load(refresh: _nextPage == 1),
                              child: Text(tr('Try again')),
                            ),
                          ],
                        )
                      : items.isEmpty
                      ? Column(
                          children: [
                            const SizedBox(height: 64),
                            Icon(
                              Icons.people_outline_rounded,
                              size: 48,
                              color: Theme.of(
                                context,
                              ).colorScheme.onSurfaceVariant,
                            ),
                            const SizedBox(height: 12),
                            Text(tr('No applicants yet.')),
                          ],
                        )
                      : _nextPage != null
                      ? OutlinedButton(
                          onPressed: _load,
                          child: Text(tr('Load more applicants')),
                        )
                      : const SizedBox.shrink(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ApplicationDetailsScreen extends StatelessWidget {
  const ApplicationDetailsScreen({super.key, required this.application});

  final ApplicationModel application;

  Future<void> _openResume(BuildContext context, ResumeModel resume) async {
    final state = AppScope.of(context);
    if (resume.mimeType == 'application/pdf' ||
        resume.originalName.toLowerCase().endsWith('.pdf')) {
      await Navigator.push(
        context,
        MaterialPageRoute<void>(
          builder: (_) => ResumePreviewScreen(
            resume: resume,
            loadFile: () => state.downloadResume(resume.id),
          ),
        ),
      );
      return;
    }

    try {
      final bytes = await state.downloadResume(resume.id);
      if (!context.mounted) return;
      final extension = resume.originalName.toLowerCase().endsWith('.docx')
          ? 'docx'
          : 'doc';
      await FilePicker.saveFile(
        fileName: 'resume-${resume.id}.$extension',
        bytes: bytes,
        mimeType: resume.mimeType,
      );
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error is ApiException
                ? error.friendlyMessage
                : tr('Could not download resume.'),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = application.applicant;
    final profile = application.applicantProfile;
    final resume = application.resume;
    final name = user?.name ?? tr('Job seeker');
    final created = application.createdAt?.toLocal();
    final fields = {
      'Email Address': user?.email,
      'Phone': profile?.phone ?? user?.phone,
      'Location': profile?.location,
      'Cover letter': application.coverLetter,
      'Skills': profile?.skills.join(' · '),
      'Work experience': profile?.workExperience.join('\n'),
      'Education': profile?.education,
      'Employer notes': application.employerNotes,
    };
    return Scaffold(
      appBar: AppBar(title: Text(tr('Application details'))),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    ProfileAvatar(
                      name: name,
                      imageUrl: user?.avatarUrl,
                      radius: 30,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      name,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (profile?.headline?.isNotEmpty ?? false)
                      Text(profile!.headline!, textAlign: TextAlign.center),
                    const Divider(height: 24),
                    Text(
                      application.job?.title ?? tr('Job application'),
                      textAlign: TextAlign.center,
                    ),
                    if (created != null)
                      Text(
                        "${tr('Applied')} · ${Formatters.shortDate(created)} · ${TimeOfDay.fromDateTime(created).format(context)}",
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    const SizedBox(height: 8),
                    StatusBadge.application(application.status),
                    if (user != null) ...[
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        onPressed: () =>
                            _startApplicantChat(context, application),
                        icon: const Icon(Icons.chat_bubble_outline),
                        label: Text(tr('Start Chat')),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            if (resume != null)
              Card(
                margin: const EdgeInsets.symmetric(vertical: 10),
                child: ListTile(
                  leading: const Icon(
                    Icons.description_outlined,
                    color: AppTheme.primary,
                  ),
                  title: Text(resume.title),
                  subtitle: Text(
                    '${resume.originalName} · ${Formatters.fileSize(resume.fileSize)}',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _openResume(context, resume),
                ),
              ),
            Card(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final field in fields.entries)
                      if (field.value?.trim().isNotEmpty ?? false) ...[
                        const SizedBox(height: 16),
                        Text(
                          tr(field.key),
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 4),
                        SelectableText(field.value!),
                      ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
