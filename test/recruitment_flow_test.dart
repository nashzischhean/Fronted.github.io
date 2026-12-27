import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:job_finder_app/core/network/api_client.dart';
import 'package:job_finder_app/core/theme/app_theme.dart';
import 'package:job_finder_app/core/utils/job_calendar.dart';
import 'package:job_finder_app/data/models/job_model.dart';
import 'package:job_finder_app/state/app_scope.dart';
import 'package:job_finder_app/state/app_state.dart';
import 'package:job_finder_app/ui/screens/auth/login_screen.dart';
import 'package:job_finder_app/ui/screens/employer/applicants_screen.dart';
import 'package:job_finder_app/ui/screens/jobs/home_jobs_screen.dart';
import 'package:job_finder_app/ui/screens/jobs/job_detail_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

http.Response _json(Map<String, dynamic> body, [int status = 200]) =>
    http.Response(
      jsonEncode(body),
      status,
      headers: {'content-type': 'application/json'},
    );

const _job = {
  'id': 42,
  'category_id': 5,
  'title': 'Product designer',
  'description': 'Design apps',
  'posting_date': '2026-12-17',
  'deadline': '2026-12-29',
  'applications_count': 2,
  'status': 'expired',
  'salary_type': 'competitive',
};

Future<void> _pump(
  WidgetTester tester,
  Widget home,
  List<http.Request> requests, {
  String? role,
  bool testInbox = false,
  String baseUrl = 'https://example.test/api/v1',
}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  SharedPreferences.setMockInitialValues({
    if (role != null) 'jc_auth_token': 'test-token',
  });
  final messages = <Map<String, dynamic>>[];
  final api = ApiClient(
    baseUrl: baseUrl,
    httpClient: MockClient((request) async {
      requests.add(request);
      final user = {
        'id': 7,
        'name': 'Sok',
        'email': 'sok@example.com',
        'role': role,
      };
      switch (request.url.path) {
        case '/api/v1/messages/conversations':
          if (request.method == 'POST') {
            return _json({
              'data': {
                'user': {
                  'id': 101,
                  'name': 'Dara',
                  'email': 'candidate1@example.com',
                },
              },
            });
          }
          return _json({'data': []});
        case '/api/v1/messages/101':
          return _json({'data': messages});
        case '/api/v1/messages':
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          final message = {
            'id': 1,
            'sender_id': 7,
            'receiver_id': body['receiver_id'],
            'body': body['body'],
          };
          messages.add(message);
          messages.add({
            'id': 2,
            'sender_id': 101,
            'receiver_id': 7,
            'body': 'Thank you for contacting me.',
          });
          return _json({'data': message}, 201);
        case '/api/v1/auth/me':
          return _json({'user': user});
        case '/api/v1/auth/forgot-password':
          return _json({
            'message': 'Check your email.',
            if (testInbox) 'delivery': 'mailpit',
          });
        case '/api/v1/auth/reset-password':
          if (jsonDecode(request.body)['token'] != 'ab' * 32) {
            return _json({
              'message': 'The reset code is invalid or expired.',
            }, 422);
          }
          return _json({'message': 'Password reset successfully.'});
        case '/api/v1/seeker/profile':
          return _json({
            'user': user,
            'profile': {'id': 1, 'user_id': 7},
          });
        case '/api/v1/categories':
          return _json({
            'data': [
              {'id': 5, 'name': 'Design'},
            ],
          });
        case '/api/v1/notifications':
          return _json({
            'notifications': {'data': []},
          });
        case '/api/v1/employer/jobs':
          if (request.method == 'POST') return _json({'data': _job}, 201);
          return _json({
            'data': [_job],
          });
        case '/api/v1/employer/jobs/42':
        case '/api/v1/jobs/42':
          return _json({'data': _job});
        case '/api/v1/employer/applications':
          final page = int.parse(request.url.queryParameters['page']!);
          return _json({
            'current_page': page,
            'last_page': 2,
            'total': 2,
            'data': [
              {
                'id': page,
                'job_id': 42,
                'user_id': 100 + page,
                'job': _job,
                'status': 'reviewing',
                'created_at': '2026-12-19T04:00:00Z',
                'user': {
                  'id': 100 + page,
                  'name': page == 1 ? 'Dara' : 'Sophea',
                  'email': 'candidate$page@example.com',
                  'seeker_profile': {
                    'phone': '012345678',
                    'skills': ['Dart'],
                  },
                },
                'cover_letter': 'I design mobile apps.',
                'resume': {
                  'id': 91,
                  'title': 'My CV',
                  'original_filename': 'resume.pdf',
                },
              },
            ],
          });
        case '/api/v1/jobs':
        case '/api/v1/saved-jobs':
        case '/api/v1/applications':
        case '/api/v1/resumes':
          return _json({'data': []});
        default:
          fail('Unexpected request ${request.url}');
      }
    }),
  );
  final state = AppState(apiClient: api);
  addTearDown(state.dispose);
  await state.initialize();
  await tester.pumpWidget(
    AppScope(
      state: state,
      child: MaterialApp(theme: AppTheme.lightTheme, home: home),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('employer contacts an applicant and reads their reply', (
    tester,
  ) async {
    final requests = <http.Request>[];
    await _pump(tester, const ApplicantsScreen(), requests, role: 'employer');

    await _tap(tester, find.text('Start Chat'));
    expect(find.text('Dara'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Hello Dara');
    await _tap(tester, find.byTooltip('Send message'));

    final sent = requests.singleWhere(
      (request) =>
          request.method == 'POST' && request.url.path == '/api/v1/messages',
    );
    expect(jsonDecode(sent.body)['receiver_id'], 101);
    expect(jsonDecode(sent.body)['body'], 'Hello Dara');
    expect(find.text('Hello Dara'), findsOneWidget);
    expect(find.text('Thank you for contacting me.'), findsOneWidget);
    await _tap(tester, find.byTooltip('Refresh'));
    expect(
      requests
          .where((request) => request.url.path == '/api/v1/messages/101')
          .length,
      3,
    );
  });

  test(
    'job dates use midnight in Cambodia and include the whole expiration day',
    () {
      final job = JobModel.fromJson({
        ..._job,
        'status': 'published',
      }).copyWith(isSaved: true);
      expect(job.applicationsCount, 2);
      expect(
        job.statusOn(JobCalendar.day(DateTime.utc(2026, 12, 16, 16, 59))),
        'scheduled',
      );
      expect(
        job.statusOn(JobCalendar.day(DateTime.utc(2026, 12, 16, 17))),
        'published',
      );
      expect(
        job.statusOn(JobCalendar.day(DateTime.utc(2026, 12, 29, 16, 59))),
        'published',
      );
      expect(
        job.statusOn(JobCalendar.day(DateTime.utc(2026, 12, 29, 17))),
        'expired',
      );
      expect(
        JobModel.fromJson({
          ..._job,
          'status': 'rejected',
        }).statusOn(DateTime(2027)),
        'rejected',
      );
      expect(JobModel.fromJson({}).acceptsApplications, isTrue);
    },
  );

  testWidgets(
    'login requests an email code and resets only after confirmation',
    (tester) async {
      final requests = <http.Request>[];
      await _pump(tester, const LoginScreen(), requests);
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.first, '  sok@example.com  ');
      await _tap(tester, find.text('Forgot Password?'));
      await _tap(tester, find.text('Send reset code'));
      expect(requests.single.url.path, '/api/v1/auth/forgot-password');
      expect(jsonDecode(requests.single.body), {'email': 'sok@example.com'});
      expect(find.text('Open test inbox'), findsNothing);
      await tester.enterText(fields.at(1), '123456789');
      await tester.enterText(fields.at(2), 'newPassword');
      await tester.enterText(fields.at(3), 'mismatch');
      final reset = find.widgetWithText(FilledButton, 'Reset password');
      await _tap(tester, reset);
      expect(find.text('Passwords do not match'), findsOneWidget);
      expect(
        find.text('Paste the full 64-character code from the email.'),
        findsOneWidget,
      );
      expect(requests, hasLength(1));
      await tester.enterText(fields.at(3), 'newPassword');
      await _tap(tester, reset);
      expect(requests, hasLength(1));
      await tester.enterText(fields.at(1), 'c' * 64);
      await _tap(tester, reset);
      expect(
        find.text('The reset code is invalid or expired.'),
        findsOneWidget,
      );
      await tester.enterText(fields.at(1), '  ${'AB' * 16} ${'ab' * 16}  ');
      await tester.pumpAndSettle();
      expect(find.text('The reset code is invalid or expired.'), findsNothing);
      await _tap(tester, reset);
      expect(requests.last.url.path, '/api/v1/auth/reset-password');
      expect(jsonDecode(requests.last.body), {
        'email': 'sok@example.com',
        'token': 'ab' * 32,
        'password': 'newPassword',
        'password_confirmation': 'newPassword',
      });
      expect(find.text('Sign In'), findsOneWidget);
      expect(find.text('sok@example.com'), findsOneWidget);
      expect(find.text('newPassword'), findsNothing);
    },
  );

  testWidgets('local test inbox supports resend and changing the address', (
    tester,
  ) async {
    final requests = <http.Request>[];
    await _pump(
      tester,
      const LoginScreen(),
      requests,
      testInbox: true,
      baseUrl: 'http://127.0.0.1:8000/api/v1',
    );
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.first, 'sok@example.com');
    await _tap(tester, find.text('Forgot Password?'));
    await _tap(tester, find.text('Send reset code'));
    expect(find.text('Open test inbox'), findsOneWidget);
    expect(find.text('Resend code'), findsNothing);
    await tester.enterText(fields.at(1), 'c' * 64);
    await tester.pump(const Duration(minutes: 1));
    await _tap(tester, find.text('Resend code'));
    expect(requests, hasLength(2));
    expect(
      tester.widget<TextFormField>(fields.at(1)).controller!.text,
      isEmpty,
    );
    await _tap(tester, find.byTooltip('Change email'));
    expect(find.text('Open test inbox'), findsNothing);
    expect(find.text('Send reset code'), findsOneWidget);
  });

  testWidgets('emulator users get the address to open on the server PC', (
    tester,
  ) async {
    await _pump(
      tester,
      const LoginScreen(),
      [],
      testInbox: true,
      baseUrl: 'http://10.0.2.2:8000/api/v1',
    );
    await tester.enterText(find.byType(TextFormField).first, 'sok@example.com');
    await _tap(tester, find.text('Forgot Password?'));
    await _tap(tester, find.text('Send reset code'));
    expect(find.text('Open test inbox'), findsNothing);
    expect(find.text('http://127.0.0.1:8025/'), findsOneWidget);
    await _tap(tester, find.byTooltip('Change email'));
  });

  testWidgets(
    'employer can page through applicants and open the application from either entry',
    (tester) async {
      final requests = <http.Request>[];
      await _pump(tester, const HomeJobsScreen(), requests, role: 'employer');
      await _tap(tester, find.text('Account').last);
      await _tap(tester, find.text('Applicants'));
      expect(requests.last.headers['authorization'], 'Bearer test-token');
      expect(requests.last.url.queryParameters, {'page': '1'});
      expect(find.text('Dara'), findsOneWidget);
      await _tap(tester, find.text('Load more applicants'));
      expect(requests.last.url.queryParameters, {'page': '2'});
      expect(find.text('Load more applicants'), findsNothing);
      await _tap(tester, find.text('Sophea'));
      expect(find.text('Product designer'), findsOneWidget);
      expect(find.text('Reviewing'), findsOneWidget);
      expect(find.text('candidate2@example.com'), findsOneWidget);
      expect(find.text('012345678'), findsOneWidget);
      expect(find.text('I design mobile apps.'), findsOneWidget);
      expect(find.text('My CV'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();
      await _tap(tester, find.text('My jobs'));
      expect(find.text('Expired'), findsOneWidget);
      await _tap(tester, find.text('Applicants (2)'));
      expect(requests.last.url.queryParameters, {'job_id': '42', 'page': '1'});
      expect(find.text('Dara'), findsOneWidget);
    },
  );

  testWidgets('employer picks inclusive job dates and edits existing dates', (
    tester,
  ) async {
    final requests = <http.Request>[];
    await _pump(tester, const HomeJobsScreen(), requests, role: 'employer');
    await _tap(tester, find.text('My jobs'));
    await _tap(tester, find.text('Create job'));
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.first, 'Graphic designer');
    await _tap(tester, find.text('Category'));
    await _tap(tester, find.text('Design').last);
    await _tap(
      tester,
      find.widgetWithText(DropdownButtonFormField<String>, 'Salary type'),
    );
    await _tap(tester, find.text('Competitive').last);
    await tester.enterText(fields.last, 'Work on our mobile app.');
    final submit = find.text('Submit for review');
    await _tap(tester, submit);
    expect(find.text('Choose an expiration date.'), findsOneWidget);
    expect(requests.where((r) => r.method == 'POST'), isEmpty);
    for (final label in ['Posting date', 'Expiration date']) {
      await _tap(tester, find.widgetWithText(TextFormField, label));
      expect(find.byType(DatePickerDialog), findsOneWidget);
      await _tap(tester, find.text('OK'));
    }
    await _tap(tester, submit);
    final create = requests.singleWhere((r) => r.method == 'POST');
    final payload = jsonDecode(create.body);
    expect(payload['status'], 'draft');
    expect(payload['posting_date'], JobCalendar.apiDate(JobCalendar.day()));
    expect(payload['deadline'], payload['posting_date']);

    await _tap(tester, find.byTooltip('Job post actions'));
    await _tap(tester, find.text('Edit job post'));
    expect(find.text('Dec 17, 2026'), findsOneWidget);
    expect(find.text('Dec 29, 2026'), findsOneWidget);
    await _tap(tester, find.text('Save changes'));
    final update = requests.singleWhere((r) => r.method == 'PUT');
    expect(jsonDecode(update.body)['posting_date'], '2026-12-17');
    expect(jsonDecode(update.body)['deadline'], '2026-12-29');
  });

  testWidgets(
    'expired detail replaces a stale Apply action and shows both dates',
    (tester) async {
      final stale = JobModel.fromJson({'id': 42, 'status': 'published'});
      final requests = <http.Request>[];
      await _pump(
        tester,
        JobDetailScreen(job: stale),
        requests,
        role: 'job_seeker',
      );
      expect(find.text('Posting date · Dec 17, 2026'), findsOneWidget);
      expect(find.text('Expiration date · Dec 29, 2026'), findsOneWidget);
      expect(find.text('Apply now'), findsNothing);
      expect(
        tester
            .widget<FilledButton>(find.widgetWithText(FilledButton, 'Expired'))
            .onPressed,
        isNull,
      );
      expect(requests.where((r) => r.method == 'POST'), isEmpty);
    },
  );
}
