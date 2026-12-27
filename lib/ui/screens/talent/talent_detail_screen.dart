import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:job_finder_app/l10n/app_localizations.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/talent_model.dart';
import '../../../state/app_scope.dart';
import '../../widgets/empty_state_view.dart';
import '../../widgets/profile_avatar.dart';
import 'talent_contact_bar.dart';

const _sectionNames = ['Personal Info', 'Education & Skill', 'Work Experience'];
const _detailTextStyle = TextStyle(fontSize: 14, height: 1.4);

class TalentDetailScreen extends StatefulWidget {
  const TalentDetailScreen({
    super.key,
    required this.candidateId,
    this.initialCandidate,
  });

  final int candidateId;
  final TalentCandidateModel? initialCandidate;

  @override
  State<TalentDetailScreen> createState() => _TalentDetailScreenState();
}

class _TalentDetailScreenState extends State<TalentDetailScreen> {
  late Future<TalentCandidateModel> _candidateFuture;
  final _tabsKey = GlobalKey();
  final _sectionKeys = List.generate(_sectionNames.length, (_) => GlobalKey());
  bool _initialized = false;
  int? _scrollingTo;
  int _selectedSection = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    _candidateFuture = _fetch();
  }

  Future<TalentCandidateModel> _fetch() =>
      AppScope.of(context).talentRepository.fetchCandidate(widget.candidateId);

  Future<void> _reload() async {
    final next = _fetch();
    setState(() {
      _candidateFuture = next;
    });
    try {
      await next;
    } catch (_) {
      // FutureBuilder shows the error with a retry action.
    }
  }

  Future<void> _selectSection(int index) async {
    final target = _sectionKeys[index].currentContext;
    if (target == null) return;
    setState(() => _selectedSection = index);
    // A short final section may never reach the top. Keep the tapped tab
    // selected until the user scrolls again.
    _scrollingTo = index;
    await Scrollable.ensureVisible(
      target,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
    );
    if (_scrollingTo == index) _scrollingTo = null;
  }

  bool _trackScroll(ScrollUpdateNotification event) {
    if (event.depth != 0) return false;
    if (event.dragDetails != null) _scrollingTo = null;
    if (_scrollingTo != null) return false;
    final tabs = _tabsKey.currentContext?.findRenderObject() as RenderBox?;
    if (tabs == null || !tabs.hasSize) return false;
    final threshold =
        tabs.localToGlobal(tabs.size.bottomLeft(Offset.zero)).dy + 10;
    var index = 0;
    if (event.metrics.extentAfter < 1 && event.metrics.extentBefore > 0) {
      index = _sectionKeys.length - 1;
    } else {
      for (var i = 1; i < _sectionKeys.length; i++) {
        final section =
            _sectionKeys[i].currentContext?.findRenderObject() as RenderBox?;
        if (section != null &&
            section.localToGlobal(Offset.zero).dy <= threshold) {
          index = i;
        }
      }
    }
    if (index != _selectedSection) setState(() => _selectedSection = index);
    return false;
  }

  Future<void> _copyCandidateId() async {
    await Clipboard.setData(ClipboardData(text: widget.candidateId.toString()));
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(tr('Candidate ID copied.'))));
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: FutureBuilder<TalentCandidateModel>(
            future: _candidateFuture,
            initialData: widget.initialCandidate,
            builder: (context, snapshot) {
              final candidate = snapshot.data;
              final error = snapshot.error;
              return Scaffold(
                appBar: AppBar(
                  centerTitle: true,
                  title: Text(tr('Candidate profile')),
                  actions: [
                    PopupMenuButton<String>(
                      tooltip: tr('More options'),
                      icon: const Icon(Icons.more_horiz_rounded),
                      onSelected: (_) => _copyCandidateId(),
                      itemBuilder: (_) => [
                        PopupMenuItem(
                          value: 'copy_id',
                          child: Text(tr('Copy profile ID')),
                        ),
                      ],
                    ),
                  ],
                ),
                bottomNavigationBar: candidate != null
                    ? TalentContactBar(
                        candidate: candidate,
                        loading:
                            snapshot.connectionState == ConnectionState.waiting,
                      )
                    : null,
                body: SafeArea(
                  top: false,
                  bottom: candidate == null,
                  child: snapshot.hasError
                      ? EmptyStateView(
                          icon: Icons.cloud_off_outlined,
                          title: 'Could not load this candidate profile.',
                          subtitle: error is ApiException
                              ? error.friendlyMessage
                              : 'Please try again.',
                          actionLabel: 'Try again',
                          onAction: _reload,
                        )
                      : candidate == null
                      ? const Center(child: CircularProgressIndicator())
                      : _profile(candidate),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _profile(TalentCandidateModel candidate) {
    return RefreshIndicator(
      onRefresh: _reload,
      child: NotificationListener<ScrollUpdateNotification>(
        onNotification: _trackScroll,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: _ProfileHero(candidate: candidate),
              ),
            ),
            PinnedHeaderSliver(
              child: _SectionTabs(
                key: _tabsKey,
                selected: _selectedSection,
                onSelected: _selectSection,
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _Section(
                      key: _sectionKeys[0],
                      icon: Icons.person_outline_rounded,
                      title: _sectionNames[0],
                      child: _PersonalInfo(candidate: candidate),
                    ),
                    const SizedBox(height: 12),
                    _Section(
                      key: _sectionKeys[1],
                      icon: Icons.school_outlined,
                      title: _sectionNames[1],
                      child: _Education(candidate: candidate),
                    ),
                    const SizedBox(height: 12),
                    _Section(
                      key: _sectionKeys[2],
                      icon: Icons.work_outline_rounded,
                      title: _sectionNames[2],
                      child: candidate.workExperience.isEmpty
                          ? Text(
                              tr('No work experience yet'),
                              style: TextStyle(
                                color: Theme.of(
                                  context,
                                ).colorScheme.onSurfaceVariant,
                                fontSize: 14,
                              ),
                            )
                          : Column(
                              children: [
                                for (final (i, entry)
                                    in candidate.workExperience.indexed)
                                  _WorkExperienceItem(
                                    entry: entry,
                                    isLast:
                                        i ==
                                        candidate.workExperience.length - 1,
                                  ),
                              ],
                            ),
                    ),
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

bool _hasText(String? value) => value?.trim().isNotEmpty == true;

String _employmentTypeLabel(String value) => tr(switch (value) {
  'full_time' => 'Full-time',
  'part_time' => 'Part-time',
  'contract' => 'Contract',
  'internship' => 'Internship',
  'flexible' => 'Flexible',
  _ => value,
});

String _genderLabel(String value) => switch (value) {
  'female' => 'Female',
  'male' => 'Male',
  'other' => 'Other',
  _ => value,
};

class _ProfileHero extends StatelessWidget {
  const _ProfileHero({required this.candidate});

  final TalentCandidateModel candidate;

  String get _salary {
    final min = candidate.expectedSalaryMin ?? candidate.expectedSalary;
    final max = candidate.expectedSalaryMax ?? candidate.expectedSalary;
    final month = tr('month');
    if (min == null && max == null) return tr('Negotiable');
    if (min == null) return "${tr('Up to')} \$$max/$month";
    if (max == null) return "${tr('From')} \$$min/$month";
    return min == max ? '\$$min/$month' : '\$$min–\$$max/$month';
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                ProfileAvatar(
                  name: candidate.name,
                  radius: 32,
                  imageUrl: candidate.avatarUrl,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 10,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            candidate.name,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          if (candidate.isActive)
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.circle,
                                  color: AppTheme.accent,
                                  size: 7,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  tr('Online'),
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppTheme.accent,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            )
                          else if (candidate.lastActiveAt != null)
                            Text(
                              tr(candidate.recentActivityLabel),
                              style: TextStyle(
                                fontSize: 12,
                                color: Theme.of(
                                  context,
                                ).colorScheme.onSurfaceVariant,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _hasText(candidate.headline)
                            ? candidate.headline!.trim()
                            : tr('Job seeker'),
                        style: _detailTextStyle,
                      ),
                      if (_hasText(candidate.location)) ...[
                        const SizedBox(height: 3),
                        Row(
                          children: [
                            Icon(
                              Icons.place_outlined,
                              color: Theme.of(
                                context,
                              ).colorScheme.onSurfaceVariant,
                              size: 15,
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                candidate.location!.trim(),
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: AppTheme.primary.withValues(alpha: 0.07),
                borderRadius: BorderRadius.circular(10),
              ),
              child: _InfoLine(
                'Expected salary',
                _salary,
                valueStyle: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.primary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionTabs extends StatelessWidget {
  const _SectionTabs({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  final int selected;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (index, label) in _sectionNames.indexed)
                Expanded(
                  flex: index == 0 ? 30 : 35,
                  child: Semantics(
                    selected: selected == index,
                    button: true,
                    child: InkWell(
                      onTap: () => onSelected(index),
                      child: Container(
                        alignment: Alignment.center,
                        constraints: const BoxConstraints(minHeight: 46),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 2,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          border: Border(
                            bottom: BorderSide(
                              color: selected == index
                                  ? AppTheme.primary
                                  : Theme.of(
                                      context,
                                    ).colorScheme.outlineVariant,
                              width: selected == index ? 2 : 1,
                            ),
                          ),
                        ),
                        child: Text(
                          tr(label),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: selected == index
                                ? AppTheme.primary
                                : Theme.of(
                                    context,
                                  ).colorScheme.onSurfaceVariant,
                            fontSize: 12.5,
                            height: 1.35,
                            fontWeight: selected == index
                                ? FontWeight.w700
                                : FontWeight.w500,
                          ),
                        ),
                      ),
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

class _Section extends StatelessWidget {
  const _Section({
    super.key,
    required this.icon,
    required this.title,
    required this.child,
  });

  final IconData icon;
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(icon, color: AppTheme.primary, size: 21),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    tr(title),
                    style: const TextStyle(
                      fontSize: 16,

                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            child,
          ],
        ),
      ),
    );
  }
}

class _InfoLine extends StatelessWidget {
  const _InfoLine(this.label, this.value, {this.valueStyle});

  final String label;
  final String value;
  final TextStyle? valueStyle;

  @override
  Widget build(BuildContext context) {
    // Long values and translations get their own line on narrow phones.
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 12,
      runSpacing: 3,
      children: [
        Text(
          tr(label),
          style: _detailTextStyle.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        Text(
          value,
          style:
              valueStyle ??
              _detailTextStyle.copyWith(fontWeight: FontWeight.w500),
        ),
      ],
    );
  }
}

class _PersonalInfo extends StatelessWidget {
  const _PersonalInfo({required this.candidate});

  final TalentCandidateModel candidate;

  @override
  Widget build(BuildContext context) {
    final years = candidate.experienceYears;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 10,
      children: [
        if (_hasText(candidate.employmentType))
          _InfoLine(
            'Employment type',
            _employmentTypeLabel(candidate.employmentType!),
          ),
        _InfoLine(
          'Experience',
          years > 0
              ? "$years ${tr(years == 1 ? 'year' : 'years')}"
              : tr('Not provided'),
        ),
        if (_hasText(candidate.availability))
          _InfoLine(
            'Availability',
            tr(switch (candidate.availability) {
              'immediately' => 'Immediately',
              'within_2_weeks' => 'Within two weeks',
              'within_1_month' => 'Within one month',
              'to_discuss' => 'To discuss',
              _ => candidate.availability!,
            }),
          ),
        if (candidate.age != null)
          _InfoLine('Age', "${candidate.age} ${tr('yrs')}"),
        if (_hasText(candidate.gender) &&
            candidate.gender != 'prefer_not_to_say')
          _InfoLine('Gender', tr(_genderLabel(candidate.gender!))),
        if (_hasText(candidate.bio)) ...[
          const Divider(height: 6),
          Text(
            candidate.bio!.trim(),
            style: _detailTextStyle.copyWith(height: 1.55),
          ),
        ],
      ],
    );
  }
}

class _Education extends StatelessWidget {
  const _Education({required this.candidate});

  final TalentCandidateModel candidate;

  @override
  Widget build(BuildContext context) {
    final groups = <Widget>[
      if (_hasText(candidate.education))
        _InfoLine('Education', candidate.education!.trim()),
      if (candidate.skills.isNotEmpty)
        _group(
          'Skills',
          Wrap(
            spacing: 7,
            runSpacing: 7,
            children: [
              for (final skill in candidate.skills)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    color: AppTheme.primary.withValues(alpha: 0.07),
                  ),
                  child: Text(
                    skill,
                    style: const TextStyle(
                      color: AppTheme.primary,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
            ],
          ),
        ),
      if (candidate.certificates.isNotEmpty)
        _group(
          'Certificates',
          Text(
            candidate.certificates.join('\n'),
            style: _detailTextStyle.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      if (candidate.languages.isNotEmpty)
        _group(
          'Languages',
          Column(
            children: [
              for (final (index, language) in candidate.languages.indexed) ...[
                if (index > 0) const SizedBox(height: 12),
                _LanguageProfileItem(language),
              ],
            ],
          ),
        ),
    ];
    if (groups.isEmpty) {
      return Text(
        tr('Education and skills have not been added yet.'),
        style: _detailTextStyle.copyWith(
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (index, group) in groups.indexed) ...[
          if (index > 0) const Divider(height: 26),
          group,
        ],
      ],
    );
  }

  Widget _group(String label, Widget child) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        tr(label),
        style: _detailTextStyle.copyWith(fontWeight: FontWeight.w600),
      ),
      const SizedBox(height: 9),
      child,
    ],
  );
}

class _LanguageProfileItem extends StatelessWidget {
  const _LanguageProfileItem(this.value);

  final String value;
  static final _pattern = RegExp(
    r'^(.+?)(?:\s*[-:|]\s*|\s+)(beginner|elementary|intermediate|upper[- ]intermediate|advanced|fluent|native)$',
    caseSensitive: false,
  );

  @override
  Widget build(BuildContext context) {
    final match = _pattern.firstMatch(value.trim());
    final language = match?.group(1)?.trim() ?? value.trim();
    final level = match?.group(2)?.toLowerCase().replaceAll('-', ' ');
    final segments = switch (level) {
      'beginner' || 'elementary' => 2,
      'intermediate' => 3,
      'upper intermediate' || 'advanced' => 4,
      'fluent' || 'native' => 5,
      _ => 0,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: 8,
          children: [
            Text(
              language,
              style: _detailTextStyle.copyWith(
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
            Text(
              level == null
                  ? tr('Level not specified')
                  : tr(level[0].toUpperCase() + level.substring(1)),
              style: TextStyle(
                fontSize: 13,
                height: 1.4,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        if (segments > 0) ...[
          const SizedBox(height: 6),
          Row(
            spacing: 2,
            children: [
              for (var i = 0; i < 5; i++)
                Expanded(
                  child: Container(
                    height: 4,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(2),
                      color: i < segments
                          ? AppTheme.primary
                          : Theme.of(context).colorScheme.outlineVariant,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

class _WorkExperienceItem extends StatelessWidget {
  const _WorkExperienceItem({required this.entry, required this.isLast});

  final String entry;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final parsed = _ParsedWorkExperience.parse(entry);
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 12,
            child: Column(
              children: [
                const SizedBox(height: 5),
                const Icon(Icons.circle, size: 10, color: AppTheme.primary),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2,
                      color: Theme.of(context).colorScheme.outlineVariant,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    parsed.title,
                    style: _detailTextStyle.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (parsed.company != null || parsed.period != null) ...[
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (parsed.company != null)
                          Text(
                            parsed.company!,
                            style: TextStyle(
                              color: Theme.of(
                                context,
                              ).colorScheme.onSurfaceVariant,
                            ),
                          ),
                        if (parsed.period != null)
                          Text(
                            parsed.period!,
                            style: TextStyle(
                              color: Theme.of(
                                context,
                              ).colorScheme.onSurfaceVariant,
                              fontSize: 13,
                            ),
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ParsedWorkExperience {
  const _ParsedWorkExperience({required this.title, this.company, this.period});

  final String title;
  final String? company;
  final String? period;

  factory _ParsedWorkExperience.parse(String raw) {
    var details = raw.trim();
    String? period;
    final periodMatch = RegExp(r'\(([^)]+)\)\s*$').firstMatch(details);
    if (periodMatch != null) {
      period = periodMatch.group(1)?.trim();
      details = details.substring(0, periodMatch.start).trim();
    }
    final roleAndCompany = details.split(
      RegExp(r'\s+(?:at|@)\s+', caseSensitive: false),
    );
    return _ParsedWorkExperience(
      title: roleAndCompany.first.trim().isEmpty
          ? raw
          : roleAndCompany.first.trim(),
      company: roleAndCompany.length > 1 ? roleAndCompany[1].trim() : null,
      period: period,
    );
  }
}
