import 'package:flutter/material.dart';

import '../../../core/network/api_client.dart';
import '../../../data/repositories/admin_repository.dart';
import '../../../l10n/app_localizations.dart';
import '../../../state/app_scope.dart';
import '../../widgets/profile_avatar.dart';
import '../chats/chats_screen.dart';

class AdminUserProfileScreen extends StatefulWidget {
  const AdminUserProfileScreen({super.key, required this.record});
  final AdminUserRecord record;

  @override
  State<AdminUserProfileScreen> createState() => _AdminUserProfileScreenState();
}

class _AdminUserProfileScreenState extends State<AdminUserProfileScreen> {
  Future<AdminUserDetail>? _future;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _future ??= AppScope.of(
      context,
    ).adminRepository.fetchUser(widget.record.user.id);
  }

  void _retry() => setState(() {
    _future = AppScope.of(
      context,
    ).adminRepository.fetchUser(widget.record.user.id);
  });

  String _value(Object? value) {
    if (value is List) {
      final values = value
          .map(
            (item) => item is Map
                ? item.values
                      .where((v) => v != null && v.toString().trim().isNotEmpty)
                      .join(' - ')
                : item.toString(),
          )
          .where((item) => item.trim().isNotEmpty)
          .toList();
      return values.isEmpty ? tr('Not provided') : values.join('\n');
    }
    final text = value?.toString().trim() ?? '';
    return text.isEmpty ? tr('Not provided') : text;
  }

  String _date(String? raw) {
    if (raw == null || raw.isEmpty) return tr('Not provided');
    final date = DateTime.tryParse(raw)?.toLocal();
    if (date == null) return raw;
    return MaterialLocalizations.of(context).formatMediumDate(date);
  }

  Widget _section(String title, List<(String, String)> fields) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tr(title),
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          for (final field in fields)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 110,
                    child: Text(
                      tr(field.$1),
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(child: SelectableText(field.$2)),
                ],
              ),
            ),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final fallback = widget.record.user;
    return Scaffold(
      appBar: AppBar(title: Text(tr('Account profile'))),
      body: FutureBuilder<AdminUserDetail>(
        future: _future,
        builder: (context, snapshot) {
          final detail = snapshot.data;
          final user = detail?.user ?? fallback;
          final seeker = user.role == 'job_seeker';
          final profile = detail?.profile ?? const <String, dynamic>{};
          final company = detail?.company ?? const <String, dynamic>{};
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      ProfileAvatar(
                        name: user.name,
                        imageUrl: user.avatarUrl,
                        radius: 38,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        user.name,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        tr(seeker ? 'Job seeker' : 'Employer'),
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 14),
                      FilledButton.icon(
                        onPressed: () =>
                            ChatsScreen.openConversation(context, user),
                        icon: const Icon(Icons.chat_bubble_outline),
                        label: Text(tr('Message')),
                      ),
                      if (!user.isActive)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            tr(
                              'This account is suspended. Messages cannot be sent until it is active.',
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              if (snapshot.connectionState != ConnectionState.done)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (snapshot.hasError)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        Text(
                          snapshot.error is ApiException
                              ? (snapshot.error as ApiException).friendlyMessage
                              : tr('Could not load account details.'),
                          textAlign: TextAlign.center,
                        ),
                        TextButton(onPressed: _retry, child: Text(tr('Retry'))),
                      ],
                    ),
                  ),
                )
              else if (detail != null) ...[
                _section('Account details', [
                  ('Email', _value(user.email)),
                  ('Status', tr(user.isActive ? 'Active' : 'Suspended')),
                  ('Account ID', '${user.id}'),
                  ('Joined', _date(detail.createdAt)),
                  ('Last active', _date(detail.lastActiveAt)),
                  (
                    'Email verified',
                    tr(detail.emailVerifiedAt == null ? 'No' : 'Yes'),
                  ),
                ]),
                const SizedBox(height: 12),
                if (seeker)
                  _section('Personal information', [
                    ('Headline', _value(profile['headline'])),
                    ('Phone', _value(profile['phone'])),
                    ('Telegram', _value(profile['telegram'])),
                    ('Location', _value(profile['location'])),
                    ('Gender', _value(profile['gender'])),
                    ('Birth year', _value(profile['birth_year'])),
                    ('About', _value(profile['bio'])),
                    ('Education', _value(profile['education'])),
                    ('Experience', _value(profile['work_experience'])),
                    ('Skills', _value(profile['skills'])),
                    ('Languages', _value(profile['languages'])),
                    ('Certificates', _value(profile['certificates'])),
                    ('Availability', _value(profile['availability'])),
                    ('Employment type', _value(profile['employment_type'])),
                  ])
                else
                  _section('Company information', [
                    ('Company', _value(company['name'])),
                    (
                      'Verification',
                      company.isEmpty
                          ? tr('Not provided')
                          : tr(
                              company['is_verified'] == true
                                  ? 'Verified'
                                  : 'Not verified',
                            ),
                    ),
                    ('Industry', _value(company['industry'])),
                    ('Location', _value(company['location'])),
                    ('Website', _value(company['website'])),
                    ('About', _value(company['description'])),
                  ]),
              ],
            ],
          );
        },
      ),
    );
  }
}
