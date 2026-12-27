import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../l10n/app_localizations.dart';
import '../../data/models/job_model.dart';
import 'status_badge.dart';
import 'job_share_button.dart';

/// Reusable card displaying a job vacancy summary.
class JobCard extends StatelessWidget {
  const JobCard({
    super.key,
    required this.job,
    required this.onTap,
    required this.onToggleSave,
    this.showSaveButton = true,
  });

  final JobModel job;
  final VoidCallback onTap;
  final VoidCallback onToggleSave;
  final bool showSaveButton;

  @override
  Widget build(BuildContext context) {
    final companyName = job.company?.name ?? 'Employer';
    final initial = companyName.isNotEmpty ? companyName[0].toUpperCase() : 'J';

    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(13),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: AppTheme.primary.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      initial,
                      style: const TextStyle(
                        color: AppTheme.primary,
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          job.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                            color: Theme.of(context).colorScheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                companyName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.onSurfaceVariant,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                            if (job.company?.isVerified ?? false) ...[
                              const SizedBox(width: 4),
                              const Icon(
                                Icons.verified,
                                size: 14,
                                color: AppTheme.accent,
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                  JobShareButton(job: job, compact: true),
                  if (showSaveButton)
                    IconButton(
                      onPressed: onToggleSave,
                      tooltip: tr(job.isSaved ? 'Remove bookmark' : 'Save job'),
                      visualDensity: VisualDensity.compact,
                      icon: Icon(
                        job.isSaved ? Icons.bookmark : Icons.bookmark_border,
                        color: job.isSaved
                            ? AppTheme.primary
                            : Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 11),
              Wrap(
                spacing: 7,
                runSpacing: 7,
                children: [
                  _MetaPill(
                    icon: Icons.work_outline,
                    label: tr(Formatters.jobType(job.jobType)),
                  ),
                  _MetaPill(
                    icon: Icons.location_on_outlined,
                    label: job.location,
                  ),
                  if (job.deadline != null)
                    _MetaPill(
                      icon: Icons.event_outlined,
                      label:
                          "${tr('Apply by')} ${Formatters.shortDate(job.deadline)}",
                    ),
                  if (job.salaryType != null ||
                      job.salaryMin != null ||
                      job.salaryMax != null ||
                      job.isSalaryNegotiable)
                    _MetaPill(
                      icon: Icons.payments_outlined,
                      label: tr(
                        Formatters.salaryRange(
                          min: job.salaryMin,
                          max: job.salaryMax,
                          salaryType: job.salaryType,
                          currency: job.salaryCurrency,
                          isNegotiable: job.isSalaryNegotiable,
                        ),
                      ),
                      highlight: true,
                    ),
                ],
              ),
              if (job.hasApplied && job.applicationStatus != null) ...[
                const SizedBox(height: 10),
                StatusBadge.application(job.applicationStatus!),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _MetaPill extends StatelessWidget {
  const _MetaPill({
    required this.icon,
    required this.label,
    this.highlight = false,
  });

  final IconData icon;
  final String label;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final bg = highlight
        ? AppTheme.primary.withValues(alpha: 0.14)
        : Theme.of(context).colorScheme.surfaceContainerHighest;
    final fg = highlight
        ? AppTheme.primary
        : Theme.of(context).colorScheme.onSurfaceVariant;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: fg),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: highlight ? FontWeight.w600 : FontWeight.w500,
              color: highlight
                  ? AppTheme.accent
                  : Theme.of(context).colorScheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}
