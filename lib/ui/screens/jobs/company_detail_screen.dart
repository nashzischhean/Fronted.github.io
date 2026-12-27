import 'package:flutter/material.dart';
import 'package:job_finder_app/l10n/app_localizations.dart';

import '../../../core/theme/app_theme.dart';
import '../../../data/models/company_model.dart';
import '../../../state/app_scope.dart';
import '../../widgets/job_card.dart';
import 'job_detail_screen.dart';

/// Displays company details and its currently listed vacancies.
class CompanyDetailScreen extends StatelessWidget {
  const CompanyDetailScreen({super.key, required this.company});

  final CompanyModel company;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final companyJobs = state.jobs
        .where((j) => j.companyId == company.id && j.acceptsApplications)
        .toList();

    return Scaffold(
      appBar: AppBar(title: Text(company.name)),
      body: ListView(
        padding: EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 28,
                        backgroundColor: AppTheme.primary.withValues(
                          alpha: 0.1,
                        ),
                        child: Text(
                          company.name.isNotEmpty
                              ? company.name[0].toUpperCase()
                              : 'C',
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.primary,
                          ),
                        ),
                      ),
                      SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    company.name,
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                if (company.isVerified) ...[
                                  SizedBox(width: 6),
                                  Icon(
                                    Icons.verified,
                                    size: 18,
                                    color: AppTheme.accent,
                                  ),
                                ],
                              ],
                            ),
                            if (company.industry != null)
                              Text(
                                company.industry!,
                                style: TextStyle(
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.onSurfaceVariant,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 16),
                  if (company.location != null)
                    _InfoRow(Icons.location_on_outlined, company.location!),
                  if (company.companySize != null)
                    _InfoRow(Icons.groups_outlined, company.companySize!),
                  if (company.email != null)
                    _InfoRow(Icons.email_outlined, company.email!),
                  if (company.phone != null)
                    _InfoRow(Icons.phone_outlined, company.phone!),
                  if (company.website != null)
                    _InfoRow(Icons.language_outlined, company.website!),
                  if (company.description != null) ...[
                    Divider(height: 24),
                    Text(
                      tr('About Company'),
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                    SizedBox(height: 6),
                    Text(
                      company.description!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurface,
                        height: 1.45,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          SizedBox(height: 20),
          Text(
            tr('Open Positions (${companyJobs.length})'),
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          SizedBox(height: 10),
          for (final job in companyJobs) ...[
            JobCard(
              job: job,
              showSaveButton:
                  state.currentUser?.role.trim().toLowerCase() == 'job_seeker',
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => JobDetailScreen(job: job),
                  ),
                );
              },
              onToggleSave: () => state.toggleSaveJob(job),
            ),
            SizedBox(height: 12),
          ],
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow(this.icon, this.value);

  final IconData icon;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Icon(
            icon,
            size: 18,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
            ),
          ),
        ],
      ),
    );
  }
}
