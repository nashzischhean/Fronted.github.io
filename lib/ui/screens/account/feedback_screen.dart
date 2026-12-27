import 'package:flutter/material.dart';
import '../../../core/network/api_client.dart';
import '../../../l10n/app_localizations.dart';
import '../../../state/app_scope.dart';

class FeedbackScreen extends StatefulWidget {
  const FeedbackScreen({super.key});
  @override
  State<FeedbackScreen> createState() => _FeedbackScreenState();
}

class _FeedbackScreenState extends State<FeedbackScreen> {
  final form = GlobalKey<FormState>();
  final message = TextEditingController();
  String category = 'opinion';
  bool sending = false;
  @override
  void dispose() {
    message.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (!form.currentState!.validate() || sending) return;
    setState(() => sending = true);
    try {
      await AppScope.of(context).submitFeedback(category, message.text.trim());
      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr('Thank you for your feedback.'))),
      );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              error is ApiException
                  ? error.friendlyMessage
                  : tr('Could not submit feedback.'),
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => sending = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(tr('Feedback'))),
    body: Form(
      key: form,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            tr('Help us improve JobConnect'),
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 8),
          Text(
            tr(
              'Share an opinion, report a problem, or suggest an improvement or feature.',
            ),
          ),
          const SizedBox(height: 24),
          DropdownButtonFormField<String>(
            initialValue: category,
            decoration: InputDecoration(labelText: tr('Category')),
            items: [
              for (final item in [
                ('opinion', 'Opinion'),
                ('problem', 'Problem'),
                ('improvement', 'Improvement'),
                ('feature', 'Feature request'),
              ])
                DropdownMenuItem(value: item.$1, child: Text(tr(item.$2))),
            ],
            onChanged: (value) => setState(() => category = value ?? category),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: message,
            minLines: 6,
            maxLines: 10,
            maxLength: 5000,
            decoration: InputDecoration(
              labelText: tr('Your feedback'),
              alignLabelWithHint: true,
            ),
            validator: (value) => (value?.trim().isEmpty ?? true)
                ? tr('Please enter your feedback.')
                : null,
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: sending ? null : submit,
            child: Text(tr(sending ? 'Submitting...' : 'Submit')),
          ),
        ],
      ),
    ),
  );
}
