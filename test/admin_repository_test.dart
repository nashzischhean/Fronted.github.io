import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:job_finder_app/state/app_state.dart';
import 'package:job_finder_app/core/network/api_client.dart';
import 'package:job_finder_app/data/repositories/admin_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

http.Response _jsonResponse(Map<String, dynamic> body, {int statusCode = 200}) {
  return http.Response(
    jsonEncode(body),
    statusCode,
    headers: {'content-type': 'application/json'},
  );
}

void main() {
  test(
    'restores admin sessions from the authenticated user endpoint',
    () async {
      SharedPreferences.setMockInitialValues({
        'jc_auth_token': 'admin-token',
        'jc_demo_mode': false,
      });
      final requests = <http.Request>[];
      final api = ApiClient(
        baseUrl: 'https://example.test/api/v1',
        httpClient: MockClient((request) async {
          requests.add(request);
          return _jsonResponse({
            'user': {
              'id': 1,
              'name': 'HUN CHANNLYCHINCHHEAN',
              'email': 'chinchhean7@gmail.com',
              'role': 'admin',
              'status': 'active',
            },
          });
        }),
      );
      final state = AppState(apiClient: api);

      await state.initialize();

      expect(state.currentUser?.role, 'admin');
      expect(state.isAuthenticated, isTrue);
      expect(requests.map((request) => request.url.path), ['/api/v1/auth/me']);
      state.dispose();
    },
  );

  test('loads paginated admin jobs and sends moderation decisions', () async {
    final requests = <http.Request>[];
    final api = ApiClient(
      baseUrl: 'https://example.test/api/v1',
      httpClient: MockClient((request) async {
        requests.add(request);
        if (request.method == 'GET' &&
            request.url.path.endsWith('/admin/jobs')) {
          return _jsonResponse({
            'current_page': 2,
            'last_page': 3,
            'data': [
              {
                'id': 42,
                'title': 'Flutter Developer',
                'slug': 'flutter-developer',
                'description': 'Build Flutter apps',
                'location': 'Phnom Penh',
                'job_type': 'full_time',
                'experience_level': 'junior',
                'status': 'draft',
                'company': {'id': 7, 'name': 'MekongTech'},
              },
            ],
          });
        }
        return _jsonResponse({
          'data': {'id': 42, 'status': 'rejected'},
        });
      }),
    );
    api.setToken('admin-token');
    final repository = AdminRepository(api);

    final result = await repository.fetchJobs(
      query: 'Flutter',
      status: 'draft',
      page: 2,
    );
    await repository.moderateJob(
      result.items.single.id,
      status: 'rejected',
      note: 'Please update the job details.',
    );
    await repository.deleteJob(result.items.single.id);

    expect(result.items.single.id, 42);
    expect(result.items.single.status, 'draft');
    expect(result.currentPage, 2);
    expect(result.lastPage, 3);
    expect(requests.first.url.queryParameters['q'], 'Flutter');
    expect(requests.first.url.queryParameters['status'], 'draft');
    expect(requests.first.url.queryParameters['page'], '2');
    expect(requests[1].method, 'PATCH');
    expect(requests[1].url.path, '/api/v1/admin/jobs/42/moderate');
    expect(requests[1].headers['authorization'], 'Bearer admin-token');
    expect(jsonDecode(requests[1].body), {
      'status': 'rejected',
      'moderation_note': 'Please update the job details.',
    });
    expect(requests.last.method, 'DELETE');
    expect(requests.last.url.path, '/api/v1/admin/jobs/42');
  });

  test('applies admin account and report filters', () async {
    final requests = <http.Request>[];
    final api = ApiClient(
      baseUrl: 'https://example.test/api/v1',
      httpClient: MockClient((request) async {
        requests.add(request);
        return _jsonResponse({'current_page': 1, 'last_page': 1, 'data': []});
      }),
    );
    final repository = AdminRepository(api);

    await repository.fetchUsers(
      role: 'employer',
      status: 'suspended',
      query: 'Mekong',
    );
    await repository.fetchReports(query: 'salary', status: 'open');

    expect(requests[0].url.queryParameters, {
      'role': 'employer',
      'status': 'suspended',
      'q': 'Mekong',
      'page': '1',
    });
    expect(requests[1].url.queryParameters, {
      'q': 'salary',
      'status': 'open',
      'page': '1',
    });
  });

  test('updates category active state through the admin API', () async {
    late http.Request request;
    final api = ApiClient(
      baseUrl: 'https://example.test/api/v1',
      httpClient: MockClient((incoming) async {
        request = incoming;
        return _jsonResponse({
          'data': {
            'id': 7,
            'name': 'Technology',
            'slug': 'technology',
            'is_active': false,
          },
        });
      }),
    );
    final repository = AdminRepository(api);

    final category = await repository.updateCategory(
      7,
      name: 'Technology',
      isActive: false,
    );

    expect(category.isActive, isFalse);
    expect(request.method, 'PUT');
    expect(request.url.path, '/api/v1/admin/categories/7');
    expect(jsonDecode(request.body), {
      'name': 'Technology',
      'is_active': false,
    });
  });

  test('parses platform statistics from the admin endpoint', () async {
    final api = ApiClient(
      baseUrl: 'https://example.test/api/v1',
      httpClient: MockClient((request) async {
        expect(request.url.path, '/api/v1/admin/stats');
        return _jsonResponse({
          'data': {
            'total_users': 23,
            'job_seekers': 15,
            'employers': 8,
            'suspended_users': 1,
            'companies': 7,
            'verified_companies': 4,
            'total_jobs': 12,
            'draft_jobs': 2,
            'published_jobs': 8,
            'closed_jobs': 1,
            'rejected_jobs': 1,
            'applications': 31,
            'pending_applications': 5,
            'open_reports': 3,
          },
        });
      }),
    );
    final repository = AdminRepository(api);

    final stats = await repository.fetchStats();

    expect(stats.totalUsers, 23);
    expect(stats.jobSeekers, 15);
    expect(stats.employers, 8);
    expect(stats.openReports, 3);
  });
}
