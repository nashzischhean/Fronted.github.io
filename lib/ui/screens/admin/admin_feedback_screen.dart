import 'package:flutter/material.dart';
import '../../../core/network/api_client.dart';
import '../../../l10n/app_localizations.dart';
import '../../../state/app_scope.dart';

class AdminFeedbackScreen extends StatefulWidget {
  const AdminFeedbackScreen({super.key});
  @override
  State<AdminFeedbackScreen> createState() => _AdminFeedbackScreenState();
}

class _AdminFeedbackScreenState extends State<AdminFeedbackScreen> {
  int page = 1;
  late Future<Map<String, dynamic>> future;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    future = AppScope.of(context).adminRepository.fetchFeedback(page: page);
  }

  void reload() => setState(
    () =>
        future = AppScope.of(context).adminRepository.fetchFeedback(page: page),
  );
  Future<void> edit(Map item) async {
    var status = item['status'].toString();
    final note = TextEditingController(
      text: item['admin_note']?.toString() ?? '',
    );
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, update) => AlertDialog(
          title: Text(tr('Manage feedback')),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(item['message'].toString()),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: status,
                  items: [
                    for (final value in ['new', 'reviewed', 'resolved'])
                      DropdownMenuItem(value: value, child: Text(tr(value))),
                  ],
                  onChanged: (v) => update(() => status = v ?? status),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: note,
                  maxLength: 5000,
                  maxLines: 3,
                  decoration: InputDecoration(labelText: tr('Admin note')),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(tr('Cancel')),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(tr('Save')),
            ),
          ],
        ),
      ),
    );
    if (result == true && mounted) {
      try {
        await AppScope.of(context).adminRepository.updateFeedback(
          item['id'] as int,
          status,
          note.text.trim(),
        );
        if (mounted) reload();
      } catch (error) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                error is ApiException
                    ? error.friendlyMessage
                    : tr('Could not update feedback.'),
              ),
            ),
          );
        }
      }
    }
    note.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(tr('Feedback'))),
    body: FutureBuilder<Map<String, dynamic>>(
      future: future,
      builder: (context, snapshot) {
        if (!snapshot.hasData && !snapshot.hasError) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(tr('Could not load feedback.')),
                TextButton(onPressed: reload, child: Text(tr('Retry'))),
              ],
            ),
          );
        }
        final data = snapshot.data!;
        final items = (data['data'] as List).cast<Map>();
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (items.isEmpty) Center(child: Text(tr('No feedback yet.'))),
            for (final item in items)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Card(
                  child: ListTile(
                    title: Text('${item['category']} · ${item['status']}'),
                    subtitle: Text(
                      '${(item['user'] as Map?)?['name'] ?? ''} (${(item['user'] as Map?)?['role'] ?? ''})\n${item['message']}',
                      maxLines: 4,
                      overflow: TextOverflow.ellipsis,
                    ),
                    isThreeLine: true,
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => edit(item),
                  ),
                ),
              ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                TextButton(
                  onPressed: page > 1
                      ? () {
                          page--;
                          reload();
                        }
                      : null,
                  child: Text(tr('Previous')),
                ),
                Text('$page / ${data['last_page']}'),
                TextButton(
                  onPressed: page < (data['last_page'] as int)
                      ? () {
                          page++;
                          reload();
                        }
                      : null,
                  child: Text(tr('Next')),
                ),
              ],
            ),
          ],
        );
      },
    ),
  );
}
