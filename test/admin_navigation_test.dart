import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:job_finder_app/core/network/api_client.dart';
import 'package:job_finder_app/core/theme/app_theme.dart';
import 'package:job_finder_app/state/app_scope.dart';
import 'package:job_finder_app/state/app_state.dart';
import 'package:job_finder_app/ui/screens/jobs/home_jobs_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

http.Response _jsonResponse(Map<String, dynamic> body) {
  return http.Response(
    jsonEncode(body),
    200,
    headers: {'content-type': 'application/json'},
  );
}

void main() {
  testWidgets('admin dashboard shows new job notification and opens its job', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(375, 812);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({'jc_auth_token': 'admin-token'});
    var isRead = false;
    final api = ApiClient(
      baseUrl: 'https://example.test/api/v1',
      httpClient: MockClient((request) async {
        switch (request.url.path) {
          case '/api/v1/auth/me':
            return _jsonResponse({
              'user': {'id': 1, 'name': 'Admin', 'role': 'admin'},
            });
          case '/api/v1/categories':
          case '/api/v1/jobs':
          case '/api/v1/messages/conversations':
          case '/api/v1/admin/jobs':
            return _jsonResponse({'data': []});
          case '/api/v1/admin/stats':
            return _jsonResponse({'data': {}});
          case '/api/v1/notifications/read-all':
            isRead = true;
            return _jsonResponse({'message': 'ok'});
          case '/api/v1/notifications':
            return _jsonResponse({
              'notifications': {
                'data': [
                  {
                    'id': 7,
                    'user_id': 1,
                    'type': 'new_job_post',
                    'title': 'New Job Post',
                    'body': 'Company submitted a job',
                    'data': {'job_id': 42},
                    'read_at': isRead ? '2026-01-01T00:00:00Z' : null,
                  },
                ],
              },
            });
          case '/api/v1/jobs/42':
            return _jsonResponse({
              'data': {
                'id': 42,
                'title': 'Flutter Developer',
                'status': 'draft',
              },
            });
          default:
            fail('Unexpected request: ${request.url}');
        }
      }),
    );
    final state = AppState(apiClient: api);
    addTearDown(state.dispose);
    await state.initialize();
    await tester.pumpWidget(
      AppScope(
        state: state,
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const HomeJobsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(state.unreadNotificationsCount, 1);
    expect(find.byTooltip('Notifications'), findsOneWidget);
    expect(find.text('1'), findsWidgets);
    await tester.tap(find.byTooltip('Notifications'));
    await tester.pumpAndSettle();
    expect(state.unreadNotificationsCount, 0);
    expect(find.text('New Job Post'), findsOneWidget);
    await tester.tap(find.text('New Job Post'));
    await tester.pumpAndSettle();
    expect(find.text('Flutter Developer'), findsWidgets);
  });

  testWidgets('mobile admin drawer loads each directory with its own records', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(375, 812);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({
      'jc_auth_token': 'admin-token',
      'jc_demo_mode': false,
    });
    final employers = Completer<http.Response>();
    final companyFilters = <String?>[];
    final api = ApiClient(
      baseUrl: 'https://example.test/api/v1',
      httpClient: MockClient((request) async {
        switch (request.url.path) {
          case '/api/v1/auth/me':
            return _jsonResponse({
              'user': {'id': 1, 'name': 'Administrator', 'role': 'admin'},
            });
          case '/api/v1/categories':
          case '/api/v1/jobs':
          case '/api/v1/messages/conversations':
          case '/api/v1/admin/jobs':
            return _jsonResponse({'data': []});
          case '/api/v1/notifications':
            return _jsonResponse({
              'notifications': {'data': []},
            });
          case '/api/v1/admin/stats':
            return _jsonResponse({'data': {}});
          case '/api/v1/admin/users':
            expect(request.headers['authorization'], 'Bearer admin-token');
            if (request.url.queryParameters['role'] == 'employer') {
              return employers.future;
            }
            expect(request.url.queryParameters['role'], 'job_seeker');
            return _jsonResponse({
              'data': [
                {
                  'id': 7,
                  'name': 'Seeker Dara',
                  'email': 'dara@example.test',
                  'role': 'job_seeker',
                  'status': 'active',
                  'seeker_profile': {'location': 'Battambang'},
                  'company': null,
                },
              ],
            });
          case '/api/v1/admin/companies':
            expect(request.headers['authorization'], 'Bearer admin-token');
            companyFilters.add(request.url.queryParameters['is_verified']);
            return _jsonResponse({
              'data': [
                {
                  'id': 4,
                  'name': 'Sample Studio',
                  'jobs_count': 3,
                  'location': 'Kampot',
                  'is_verified': true,
                  'user': {'id': 8, 'name': 'Employer Sophea'},
                },
              ],
            });
          default:
            fail('Unexpected request: ${request.url}');
        }
      }),
    );
    final state = AppState(apiClient: api);
    addTearDown(state.dispose);
    await state.initialize();
    await tester.pumpWidget(
      AppScope(
        state: state,
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const HomeJobsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    Future<void> select(String title) async {
      await tester.tap(find.byTooltip('Open navigation menu'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(of: find.byType(Drawer), matching: find.text(title)),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.widgetWithText(AppBar, title), findsOneWidget);
    }

    await select('Job seekers');
    expect(find.text('Seeker Dara'), findsOneWidget);
    expect(find.textContaining('Battambang'), findsOneWidget);
    await select('Employers');
    expect(find.text('Seeker Dara'), findsNothing);
    employers.complete(
      _jsonResponse({
        'data': [
          {
            'id': 8,
            'name': 'Employer Sophea',
            'email': 'sophea@example.test',
            'role': 'employer',
            'status': 'suspended',
            'seeker_profile': null,
            'company': {'name': 'Sample Studio', 'is_verified': true},
          },
        ],
      }),
    );
    await tester.pumpAndSettle();
    expect(find.text('Employer Sophea'), findsOneWidget);
    expect(find.textContaining('Sample Studio'), findsOneWidget);
    expect(find.text('Restore'), findsOneWidget);
    await select('Companies');
    expect(find.text('Sample Studio'), findsOneWidget);
    expect(
      find.textContaining('Employer Sophea · 3 jobs · Kampot'),
      findsOneWidget,
    );
    expect(find.text('Unverify'), findsOneWidget);
    await tester.tap(find.byTooltip('Back to dashboard'));
    await tester.pumpAndSettle();
    expect(find.text('Platform overview'), findsOneWidget);
    for (final (metric, title) in [
      ('Job seekers', 'Job seekers'),
      ('Employers', 'Employers'),
      ('Verified companies', 'Companies'),
    ]) {
      await tester.ensureVisible(find.text(metric));
      await tester.pumpAndSettle();
      await tester.tap(find.text(metric));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(AppBar, title), findsOneWidget);
      await tester.tap(find.byTooltip('Back to dashboard'));
      await tester.pumpAndSettle();
    }
    expect(companyFilters, [null, 'true']);
  });

  testWidgets('admin job section accepts numeric success flags', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({
      'jc_auth_token': 'admin-token',
      'jc_demo_mode': false,
    });

    final api = ApiClient(
      baseUrl: 'https://example.test/api/v1',
      httpClient: MockClient((request) async {
        switch (request.url.path) {
          case '/api/v1/auth/me':
            return _jsonResponse({
              'user': {
                'id': 1,
                'name': 'Platform Admin',
                'email': 'admin@example.test',
                'role': 'admin',
                'status': 'active',
              },
            });
          case '/api/v1/categories':
          case '/api/v1/jobs':
          case '/api/v1/messages/conversations':
            return _jsonResponse({'data': []});
          case '/api/v1/notifications':
            return _jsonResponse({
              'notifications': {'data': []},
            });
          case '/api/v1/admin/stats':
            return _jsonResponse({
              'data': {
                'total_users': 0,
                'job_seekers': 0,
                'employers': 0,
                'suspended_users': 0,
                'companies': 0,
                'verified_companies': 0,
                'total_jobs': 0,
                'draft_jobs': 0,
                'published_jobs': 0,
                'closed_jobs': 0,
                'rejected_jobs': 0,
                'applications': 0,
                'pending_applications': 0,
                'open_reports': 0,
              },
            });
          case '/api/v1/admin/jobs':
            return _jsonResponse({
              'success': 1,
              'current_page': 1,
              'last_page': 1,
              'data': [],
            });
          default:
            fail('Unexpected request: ${request.method} ${request.url}');
        }
      }),
    );
    final state = AppState(apiClient: api);
    addTearDown(state.dispose);
    await state.initialize();

    await tester.pumpWidget(
      AppScope(
        state: state,
        child: const MaterialApp(home: HomeJobsScreen()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Open navigation menu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Job posts').last);
    await tester.pumpAndSettle();

    expect(find.text('No job posts found.'), findsOneWidget);
  });

  testWidgets(
    'admin can navigate app pages and see the empty moderation state',
    (tester) async {
      tester.view.physicalSize = const Size(1440, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      SharedPreferences.setMockInitialValues({
        'jc_auth_token': 'admin-token',
        'jc_demo_mode': false,
      });

      final api = ApiClient(
        baseUrl: 'https://example.test/api/v1',
        httpClient: MockClient((request) async {
          switch (request.url.path) {
            case '/api/v1/auth/me':
              return _jsonResponse({
                'user': {
                  'id': 1,
                  'name': 'Platform Admin',
                  'email': 'admin@example.test',
                  'role': 'admin',
                  'status': 'active',
                },
              });
            case '/api/v1/categories':
            case '/api/v1/jobs':
            case '/api/v1/talents':
            case '/api/v1/messages/conversations':
              return _jsonResponse({'data': []});
            case '/api/v1/notifications':
              return _jsonResponse({
                'notifications': {'data': []},
              });
            case '/api/v1/admin/stats':
              return _jsonResponse({
                'data': {
                  'total_users': 0,
                  'job_seekers': 0,
                  'employers': 0,
                  'suspended_users': 0,
                  'companies': 0,
                  'verified_companies': 0,
                  'total_jobs': 0,
                  'draft_jobs': 0,
                  'published_jobs': 0,
                  'closed_jobs': 0,
                  'rejected_jobs': 0,
                  'applications': 0,
                  'pending_applications': 0,
                  'open_reports': 0,
                },
              });
            case '/api/v1/admin/jobs':
              return _jsonResponse({
                'current_page': 1,
                'last_page': 1,
                'data': [],
              });
            default:
              fail('Unexpected request: ${request.method} ${request.url}');
          }
        }),
      );
      final state = AppState(apiClient: api);
      addTearDown(state.dispose);
      await state.initialize();

      await tester.pumpWidget(
        AppScope(
          state: state,
          child: const MaterialApp(home: HomeJobsScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Job posts'), findsWidgets);
      await tester.tap(find.text('Job posts').first);
      await tester.pumpAndSettle();
      expect(find.byType(TextField), findsOneWidget);
      expect(find.text('No job posts found.'), findsOneWidget);

      await tester.tap(find.text('Jobs').last);
      await tester.pumpAndSettle();
      expect(find.text('No matching jobs found'), findsOneWidget);

      await tester.tap(find.text('Talent').last);
      await tester.pumpAndSettle();
      expect(find.text('Recommended'), findsOneWidget);

      await tester.tap(find.text('Chats').last);
      await tester.pumpAndSettle();
      expect(find.text('Chats'), findsWidgets);

      await tester.tap(find.text('Account').last);
      await tester.pumpAndSettle();
      expect(find.text('Platform administrator'), findsOneWidget);
      expect(find.text('My resume'), findsNothing);
      expect(find.text('Post job'), findsNothing);

      tester.view.physicalSize = const Size(390, 844);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Admin').last);
      await tester.pumpAndSettle();
      expect(find.byType(TextField), findsOneWidget);
      expect(find.text('No job posts found.'), findsOneWidget);

      await tester.tap(find.byTooltip('Open navigation menu'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Administrator access').last);
      await tester.pumpAndSettle();
      expect(find.text('Available permissions'), findsOneWidget);
      expect(find.text('Platform Admin'), findsOneWidget);
    },
  );
}
