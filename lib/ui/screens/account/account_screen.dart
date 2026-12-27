import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:job_finder_app/l10n/app_localizations.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/config/api_config.dart';
import '../../../core/network/api_client.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/job_model.dart';
import '../../../data/models/resume_model.dart';
import '../../../state/app_scope.dart';
import '../../../state/app_state.dart';
import '../../widgets/language_switch.dart';
import '../../widgets/profile_avatar.dart';
import '../../widgets/profile_avatar_picker.dart';
import '../employer/applicants_screen.dart';
import '../jobs/job_detail_screen.dart';
import 'personal_info_screen.dart';
import 'settings_screen.dart';
import 'feedback_screen.dart';
import '../auth/register_screen.dart';
import 'resume_preview_screen.dart';

class AccountScreen extends StatelessWidget {
  const AccountScreen({super.key, this.onSelectTab, this.onFindJobs})
    : assert(onSelectTab != null || onFindJobs != null);

  final ValueChanged<int>? onSelectTab;
  final VoidCallback? onFindJobs;

  void _selectTab(int index) {
    if (onSelectTab != null) {
      onSelectTab!(index);
    } else if (index == 0) {
      onFindJobs?.call();
    }
  }

  Future<void> _openTelegramChannel(BuildContext context) async {
    final uri = Uri.tryParse(ApiConfig.telegramChannelUrl.trim());
    if (uri == null ||
        uri.scheme != 'https' ||
        uri.host != 't.me' ||
        uri.pathSegments.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr('Telegram channel is not configured yet.'))),
      );
      return;
    }
    try {
      if (await launchUrl(uri, mode: LaunchMode.externalApplication)) return;
    } catch (_) {
      // Show the same message if the platform cannot launch Telegram.
    }
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr('Could not open the Telegram channel.'))),
      );
    }
  }

  static Future<void> showResumeManager(BuildContext context) async {
    final state = AppScope.of(context);
    try {
      await state.loadResumes();
    } on ApiException catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.friendlyMessage)));
      return;
    }
    if (!context.mounted) return;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => SafeArea(
        child: ListenableBuilder(
          listenable: state,
          builder: (context, _) => SizedBox(
            height: MediaQuery.sizeOf(sheetContext).height * 0.72,
            child: Column(
              children: [
                Padding(
                  padding: EdgeInsets.fromLTRB(20, 18, 12, 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          tr('My resume'),
                          style: TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(sheetContext),
                        icon: Icon(Icons.close),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: state.resumes.isEmpty
                      ? Center(
                          child: Text(
                            tr('No resumes uploaded yet.'),
                            style: TextStyle(
                              color: Theme.of(
                                context,
                              ).colorScheme.onSurfaceVariant,
                            ),
                          ),
                        )
                      : ListView(
                          padding: EdgeInsets.symmetric(horizontal: 16),
                          children: [
                            for (final resume in state.resumes)
                              Card(
                                child: ListTile(
                                  onTap: () =>
                                      _openResume(sheetContext, state, resume),
                                  leading: Icon(
                                    Icons.description_outlined,
                                    color: AppTheme.primary,
                                  ),
                                  title: Text(
                                    resume.title,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  subtitle: Text(
                                    resume.isDefault
                                        ? tr('Default resume')
                                        : resume.originalName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  trailing: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      IconButton(
                                        tooltip: tr('View resume'),
                                        visualDensity: VisualDensity.compact,
                                        padding: EdgeInsets.zero,
                                        constraints: BoxConstraints.tightFor(
                                          width: 36,
                                          height: 36,
                                        ),
                                        onPressed: () => _openResume(
                                          sheetContext,
                                          state,
                                          resume,
                                        ),
                                        icon: Icon(Icons.visibility_outlined),
                                      ),
                                      if (resume.isDefault)
                                        Icon(
                                          Icons.check_circle,
                                          color: AppTheme.accent,
                                        )
                                      else
                                        IconButton(
                                          tooltip: tr('Set as default'),
                                          visualDensity: VisualDensity.compact,
                                          padding: EdgeInsets.zero,
                                          constraints: BoxConstraints.tightFor(
                                            width: 36,
                                            height: 36,
                                          ),
                                          onPressed: () async {
                                            try {
                                              await state.setDefaultResume(
                                                resume.id,
                                              );
                                            } on ApiException catch (error) {
                                              if (!sheetContext.mounted) return;
                                              ScaffoldMessenger.of(
                                                sheetContext,
                                              ).showSnackBar(
                                                SnackBar(
                                                  content: Text(
                                                    error.friendlyMessage,
                                                  ),
                                                ),
                                              );
                                            }
                                          },
                                          icon: Icon(
                                            Icons.radio_button_unchecked,
                                          ),
                                        ),
                                      IconButton(
                                        tooltip: tr('Edit resume name'),
                                        visualDensity: VisualDensity.compact,
                                        padding: EdgeInsets.zero,
                                        constraints: BoxConstraints.tightFor(
                                          width: 36,
                                          height: 36,
                                        ),
                                        onPressed: () => _renameResume(
                                          sheetContext,
                                          state,
                                          resume,
                                        ),
                                        icon: Icon(Icons.edit_outlined),
                                      ),
                                      IconButton(
                                        tooltip: tr('Delete resume'),
                                        visualDensity: VisualDensity.compact,
                                        padding: EdgeInsets.zero,
                                        constraints: BoxConstraints.tightFor(
                                          width: 36,
                                          height: 36,
                                        ),
                                        color: Theme.of(
                                          sheetContext,
                                        ).colorScheme.error,
                                        onPressed: () => _deleteResume(
                                          sheetContext,
                                          state,
                                          resume,
                                        ),
                                        icon: Icon(Icons.delete_outline),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                          ],
                        ),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(16, 8, 16, 16),
                  child: FilledButton.icon(
                    onPressed: () => _uploadResume(context, state),
                    icon: Icon(Icons.upload_file_outlined),
                    label: Text(tr('Upload resume')),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static Future<void> _renameResume(
    BuildContext context,
    AppState state,
    ResumeModel resume,
  ) async {
    final controller = TextEditingController(text: resume.title);
    var saving = false;
    String? errorText;

    Future<void> saveTitle(
      BuildContext dialogContext,
      StateSetter setDialogState,
    ) async {
      final title = controller.text.trim();
      if (title.isEmpty) {
        setDialogState(() => errorText = 'Enter a name for this resume.');
        return;
      }
      if (title == resume.title) {
        Navigator.pop(dialogContext);
        return;
      }
      setDialogState(() {
        saving = true;
        errorText = null;
      });
      try {
        await state.renameResume(resume.id, title);
        if (!context.mounted) return;
        Navigator.pop(dialogContext);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(tr('Resume name updated.'))));
      } on ApiException catch (error) {
        setDialogState(() => errorText = error.friendlyMessage);
      } catch (error) {
        setDialogState(
          () => errorText = 'Could not update resume name: $error',
        );
      } finally {
        if (dialogContext.mounted) {
          setDialogState(() => saving = false);
        }
      }
    }

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: Text(tr('Edit resume name')),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: controller,
                autofocus: true,
                maxLength: 150,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(labelText: tr('Resume name')),
                onSubmitted: (_) async {
                  if (!saving) {
                    await saveTitle(dialogContext, setDialogState);
                  }
                },
              ),
              if (errorText != null)
                Text(
                  errorText!,
                  style: TextStyle(
                    color: Theme.of(dialogContext).colorScheme.error,
                  ),
                ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: saving ? null : () => Navigator.pop(dialogContext),
              child: Text(tr('Cancel')),
            ),
            FilledButton(
              onPressed: saving
                  ? null
                  : () => saveTitle(dialogContext, setDialogState),
              child: saving
                  ? SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(tr('Save')),
            ),
          ],
        ),
      ),
    );
    controller.dispose();
  }

  static Future<void> _deleteResume(
    BuildContext context,
    AppState state,
    ResumeModel resume,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(tr('Delete resume?')),
        content: Text(
          tr(
            '"${resume.title}" will be permanently removed. A resume attached to an existing application cannot be deleted.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(tr('Cancel')),
          ),
          FilledButton.tonal(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(tr('Delete')),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        content: Row(
          children: [
            SizedBox.square(
              dimension: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            SizedBox(width: 14),
            Text(tr('Deleting resume...')),
          ],
        ),
      ),
    );
    try {
      await state.deleteResume(resume.id);
      if (!context.mounted) return;
      Navigator.of(context, rootNavigator: true).pop();
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(tr('Resume deleted.'))));
    } on ApiException catch (error) {
      if (!context.mounted) return;
      Navigator.of(context, rootNavigator: true).pop();
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.friendlyMessage)));
    } catch (error) {
      if (!context.mounted) return;
      Navigator.of(context, rootNavigator: true).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr('Could not delete resume: $error'))),
      );
    }
  }

  static Future<void> _openResume(
    BuildContext context,
    AppState state,
    ResumeModel resume,
  ) async {
    final isPdf =
        resume.mimeType.toLowerCase() == 'application/pdf' ||
        resume.originalName.toLowerCase().endsWith('.pdf');
    if (!isPdf) {
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(tr('Preview not available')),
          content: Text(
            tr(
              'In-app preview currently supports PDF resumes. Upload a PDF to view it here.',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(tr('OK')),
            ),
          ],
        ),
      );
      return;
    }

    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ResumePreviewScreen(
          resume: resume,
          loadFile: () => state.downloadResume(resume.id),
        ),
      ),
    );
  }

  static Future<void> _uploadResume(
    BuildContext context,
    AppState state,
  ) async {
    try {
      final result = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: const ['pdf', 'doc', 'docx'],
      );
      if (result == null) return;
      final file = result;
      await state.uploadResume(
        title: file.name,
        filename: file.name,
        filePath: file.path,
        bytes: file.path == null ? await file.readAsBytes() : null,
        fileSize: await file.length(),
        isDefault: state.resumes.isEmpty,
      );
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr('Resume uploaded successfully.'))),
      );
    } on ApiException catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.friendlyMessage)));
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr('Could not upload resume: $error'))),
      );
    }
  }

  Future<void> _showApplications(BuildContext context) async {
    final state = AppScope.of(context);
    try {
      await state.loadApplications();
    } on ApiException catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.friendlyMessage)));
      return;
    }
    if (!context.mounted) return;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => SafeArea(
        child: SizedBox(
          height: MediaQuery.sizeOf(sheetContext).height * 0.72,
          child: Column(
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(20, 18, 12, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        tr('Task center'),
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(sheetContext),
                      icon: Icon(Icons.close),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: state.applications.isEmpty
                    ? Center(
                        child: Text(
                          tr('You have not applied to any jobs yet.'),
                          style: TextStyle(
                            color: Theme.of(
                              context,
                            ).colorScheme.onSurfaceVariant,
                          ),
                        ),
                      )
                    : ListView(
                        padding: EdgeInsets.symmetric(horizontal: 16),
                        children: [
                          for (final application in state.applications)
                            Card(
                              child: ListTile(
                                title: Text(
                                  application.job?.title ??
                                      tr('Job application'),
                                ),
                                subtitle: Text(
                                  '${application.job?.company?.name ?? 'Employer'} · ${application.status}',
                                ),
                                trailing: application.canWithdraw
                                    ? IconButton(
                                        tooltip: tr('Withdraw application'),
                                        onPressed: () async {
                                          try {
                                            await state.withdrawApplication(
                                              application.id,
                                            );
                                          } on ApiException catch (error) {
                                            if (!sheetContext.mounted) return;
                                            ScaffoldMessenger.of(
                                              sheetContext,
                                            ).showSnackBar(
                                              SnackBar(
                                                content: Text(
                                                  error.friendlyMessage,
                                                ),
                                              ),
                                            );
                                          }
                                        },
                                        icon: Icon(
                                          Icons.close,
                                          color: Theme.of(
                                            context,
                                          ).colorScheme.onSurfaceVariant,
                                        ),
                                      )
                                    : Icon(
                                        Icons.chevron_right,
                                        color: Theme.of(
                                          context,
                                        ).colorScheme.onSurfaceVariant,
                                      ),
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

  Future<void> _showSavedJobs(BuildContext context) async {
    final state = AppScope.of(context);
    try {
      await state.loadSavedJobs();
    } on ApiException catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.friendlyMessage)));
      return;
    }
    if (!context.mounted) return;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => SafeArea(
        child: SizedBox(
          height: MediaQuery.sizeOf(sheetContext).height * 0.72,
          child: Column(
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(20, 18, 12, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        tr('Saved jobs'),
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(sheetContext),
                      icon: Icon(Icons.close),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: state.savedJobs.isEmpty
                    ? Center(
                        child: Text(
                          tr('Saved jobs will appear here.'),
                          style: TextStyle(
                            color: Theme.of(
                              context,
                            ).colorScheme.onSurfaceVariant,
                          ),
                        ),
                      )
                    : ListView(
                        padding: EdgeInsets.symmetric(horizontal: 16),
                        children: [
                          for (final job in state.savedJobs)
                            _SavedJobTile(job: job),
                        ],
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _editStatus(BuildContext context) async {
    final state = AppScope.of(context);
    final user = state.currentUser;
    final profile = state.profile;
    if (user == null || profile == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr('Profile details are not available yet.'))),
      );
      return;
    }
    final controller = TextEditingController(text: profile.headline ?? '');

    final value = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(tr('Job search status')),
        content: TextField(
          controller: controller,
          maxLength: 100,
          decoration: InputDecoration(
            hintText: tr('e.g. Looking for a marketing role'),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(tr('Cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, controller.text),
            child: Text(tr('Save')),
          ),
        ],
      ),
    );
    controller.dispose();
    if (value == null || !context.mounted) return;

    try {
      final updated = profile.copyWith(headline: value);
      await state.updateProfile(
        name: user.name,
        phone: profile.phone ?? user.phone,
        updatedProfile: updated,
      );
    } on ApiException catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.friendlyMessage)));
    }
  }

  Future<void> _openEmployerSignup(BuildContext context) async {
    final state = AppScope.of(context);
    if (state.isDemoMode) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            tr('Employer registration requires a live connection.'),
          ),
        ),
      );
      return;
    }
    await Navigator.push<void>(
      context,
      MaterialPageRoute<void>(
        builder: (_) => RegisterScreen(initialRole: 'employer'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final user = state.currentUser;
    final profile = state.profile;
    final isAdmin = user?.role.trim().toLowerCase() == 'admin';
    final isJobSeeker = user?.role.trim().toLowerCase() == 'job_seeker';
    final isEmployer = user?.role.trim().toLowerCase() == 'employer';
    final avatarUrl = user?.avatarUrl ?? profile?.avatarUrl;

    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        title: Text(tr('Account')),
        actions: [LanguageSwitch(iconOnly: true)],
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          Container(
            padding: EdgeInsets.fromLTRB(16, 18, 16, 16),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              border: Border.all(
                color: Theme.of(context).colorScheme.outlineVariant,
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    InkWell(
                      onTap: state.isBusy
                          ? null
                          : () => pickAndUploadProfilePhoto(context, state),
                      customBorder: CircleBorder(),
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          ProfileAvatar(
                            name: user?.name ?? '',
                            imageUrl: avatarUrl,
                            radius: 29,
                            backgroundColor: AppTheme.primary,
                            foregroundColor: Colors.white,
                          ),
                          Positioned(
                            right: -2,
                            bottom: -2,
                            child: Container(
                              width: 20,
                              height: 20,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.outlineVariant,
                                ),
                              ),
                              child: Icon(
                                Icons.camera_alt_outlined,
                                size: 12,
                                color: AppTheme.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            user?.name ?? tr('Job seeker'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            user?.phone ?? profile?.phone ?? user?.email ?? '',
                            style: TextStyle(
                              color: Theme.of(
                                context,
                              ).colorScheme.onSurfaceVariant,
                              fontSize: 12.5,
                            ),
                          ),
                          SizedBox(height: 3),
                          Text(
                            isAdmin
                                ? tr('Platform administrator')
                                : isEmployer
                                ? tr('Employer account')
                                : [profile?.headline, profile?.location]
                                      .whereType<String>()
                                      .where((s) => s.isNotEmpty)
                                      .join(' · '),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Theme.of(
                                context,
                              ).colorScheme.onSurfaceVariant,
                              fontSize: 11.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (isJobSeeker)
                      TextButton(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute<void>(
                            builder: (_) => PersonalInfoScreen(),
                          ),
                        ),
                        child: Text(tr('View')),
                      ),
                  ],
                ),
                if (isJobSeeker) ...[
                  SizedBox(height: 18),
                  Row(
                    children: [
                      _AccountStat(
                        value: '${state.applications.length}',
                        label: 'Applied',
                      ),
                      _AccountStat(
                        value: '${state.conversations.length}',
                        label: 'Chats',
                      ),
                      _AccountStat(
                        value: '${state.jobs.length}',
                        label: 'Jobs',
                      ),
                      _AccountStat(
                        value: '${state.savedJobs.length}',
                        label: 'Saved',
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          SizedBox(height: 14),
          if (isAdmin)
            Card(
              child: _AccountMenuRow(
                icon: Icons.admin_panel_settings_outlined,
                title: 'Admin workspace',
                onTap: () => _selectTab(1),
              ),
            )
          else if (isJobSeeker)
            Card(
              child: Padding(
                padding: EdgeInsets.fromLTRB(14, 14, 14, 12),
                child: Column(
                  children: [
                    Row(
                      children: [
                        _AccountShortcut(
                          icon: Icons.work_outline_rounded,
                          label: 'Find jobs',
                          onTap: () => _selectTab(0),
                        ),
                        _AccountShortcut(
                          icon: Icons.description_outlined,
                          label: 'My resume',
                          onTap: () => showResumeManager(context),
                        ),
                        _AccountShortcut(
                          icon: Icons.task_alt_rounded,
                          label: 'Task center',
                          onTap: () => _showApplications(context),
                        ),
                      ],
                    ),
                    Divider(height: 24),
                    _AccountMenuRow(
                      icon: Icons.work_history_outlined,
                      title: 'Job search status',
                      trailing: profile?.headline ?? tr('Add status'),
                      onTap: () => _editStatus(context),
                    ),
                  ],
                ),
              ),
            )
          else if (isEmployer)
            Card(
              child: Column(
                children: [
                  _AccountMenuRow(
                    icon: Icons.business_center_outlined,
                    title: 'My job posts',
                    onTap: () => _selectTab(2),
                  ),
                  const Divider(height: 1, indent: 50),
                  _AccountMenuRow(
                    icon: Icons.people_outline_rounded,
                    title: 'Applicants',
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                        builder: (_) => const ApplicantsScreen(),
                      ),
                    ),
                  ),
                ],
              ),
            )
          else
            Card(
              child: _AccountMenuRow(
                icon: Icons.settings_outlined,
                title: 'Settings',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => const SettingsScreen(),
                  ),
                ),
              ),
            ),
          SizedBox(height: 14),
          if (isEmployer || isJobSeeker) ...[
            Card(
              child: Column(
                children: [
                  Padding(
                    padding: EdgeInsets.fromLTRB(16, 14, 16, 4),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        tr('Employer tools'),
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                  _AccountMenuRow(
                    icon: Icons.add,
                    title: isEmployer ? 'Post job' : 'Create employer account',
                    onTap: isEmployer
                        ? () => _selectTab(2)
                        : () => _openEmployerSignup(context),
                  ),
                  Divider(height: 1, indent: 50),
                  _AccountMenuRow(
                    icon: Icons.assignment_outlined,
                    title: isEmployer ? 'Manage jobs' : 'Employer sign up',
                    onTap: isEmployer
                        ? () => _selectTab(2)
                        : () => _openEmployerSignup(context),
                  ),
                ],
              ),
            ),
            SizedBox(height: 14),
          ],
          Card(
            child: Column(
              children: [
                if (isJobSeeker) ...[
                  _AccountMenuRow(
                    icon: Icons.bookmark_border,
                    title: 'Saved jobs',
                    trailing: '${state.savedJobs.length}',
                    onTap: () => _showSavedJobs(context),
                  ),
                  Divider(height: 1, indent: 50),
                ],
                _AccountMenuRow(
                  icon: Icons.settings_outlined,
                  title: 'Settings',
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => const SettingsScreen(),
                    ),
                  ),
                ),
                Divider(height: 1, indent: 50),
                _AccountMenuRow(
                  icon: Icons.language_outlined,
                  title: 'Language',
                  trailing: state.languageCode == 'km' ? 'ខ្មែរ' : 'English',
                  onTap: () => _showLanguageInfo(context),
                ),
              ],
            ),
          ),
          SizedBox(height: 14),
          Card(
            child: Column(
              children: [
                _AccountMenuRow(
                  icon: Icons.telegram,
                  title: 'Telegram Channel',
                  onTap: () => _openTelegramChannel(context),
                ),
                Divider(height: 1, indent: 50),
                _AccountMenuRow(
                  icon: Icons.chat_bubble_outline,
                  title: 'Feedback',
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => const FeedbackScreen(),
                    ),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: state.isBusy ? null : state.logout,
            icon: Icon(Icons.logout),
            label: Text(tr('Sign out')),
          ),
          SizedBox(height: 8),
          Center(
            child: Text(
              'JobConnect Cambodia · ${state.isDemoMode ? 'Demo mode' : 'Live account'}',
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                fontSize: 11,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showLanguageInfo(BuildContext context) async {
    final state = AppScope.of(context);
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(tr('Language')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(
                state.languageCode == 'en'
                    ? Icons.radio_button_checked
                    : Icons.radio_button_unchecked,
              ),
              title: Text(tr('English')),
              onTap: () {
                state.setLanguage('en');
                Navigator.pop(dialogContext);
              },
            ),
            ListTile(
              leading: Icon(
                state.languageCode == 'km'
                    ? Icons.radio_button_checked
                    : Icons.radio_button_unchecked,
              ),
              title: Text(tr('Khmer')),
              onTap: () {
                state.setLanguage('km');
                Navigator.pop(dialogContext);
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _SavedJobTile extends StatelessWidget {
  const _SavedJobTile({required this.job});

  final JobModel job;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        title: Text(job.title),
        subtitle: Text(
          [
            job.company?.name ?? tr('Employer'),
            if (job.listingStatus == 'expired') tr('Expired'),
          ].join(' · '),
        ),
        trailing: Icon(Icons.chevron_right),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute<void>(builder: (_) => JobDetailScreen(job: job)),
        ),
      ),
    );
  }
}

class _AccountStat extends StatelessWidget {
  const _AccountStat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
          ),
          SizedBox(height: 3),
          Text(
            label,
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              fontSize: 10.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _AccountShortcut extends StatelessWidget {
  const _AccountShortcut({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 4),
          child: Column(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: AppTheme.primary.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Icon(icon, color: AppTheme.primary, size: 25),
              ),
              SizedBox(height: 7),
              Text(
                tr(label),
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AccountMenuRow extends StatelessWidget {
  const _AccountMenuRow({
    required this.icon,
    required this.title,
    required this.onTap,
    this.trailing,
  });

  final IconData icon;
  final String title;
  final String? trailing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      leading: Icon(
        icon,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
      title: Text(tr(title)),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (trailing != null)
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: 140),
              child: Text(
                tr(trailing!),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          SizedBox(width: 4),
          Icon(
            Icons.chevron_right,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ],
      ),
    );
  }
}
