import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:job_finder_app/core/network/api_client.dart';
import 'package:job_finder_app/data/repositories/employer_repository.dart';

http.Response _json(Map<String, dynamic> body, {int statusCode = 200}) {
  return http.Response(
    jsonEncode(body),
    statusCode,
    headers: {'content-type': 'application/json'},
  );
}

void main() {
  test('employer job list uses the authenticated Laravel endpoint', () async {
    late http.Request request;
    final api = ApiClient(
      baseUrl: 'https://example.test/api/v1',
      httpClient: MockClient((incoming) async {
        request = incoming;
        return _json({
          'current_page': 1,
          'last_page': 1,
          'data': [
            {
              'id': 12,
              'title': 'Accountant',
              'slug': 'accountant',
              'description': 'Manage accounts',
              'location': 'Phnom Penh',
              'job_type': 'full_time',
              'experience_level': 'junior',
              'status': 'draft',
            },
          ],
        });
      }),
    )..setToken('employer-token');

    final jobs = await EmployerRepository(api).fetchJobs();

    expect(request.method, 'GET');
    expect(request.url.path, '/api/v1/employer/jobs');
    expect(request.headers['authorization'], 'Bearer employer-token');
    expect(jobs.single.id, 12);
    expect(jobs.single.status, 'draft');
  });

  test(
    'creates a review draft and updates/deletes through employer routes',
    () async {
      final requests = <http.Request>[];
      final api = ApiClient(
        baseUrl: 'https://example.test/api/v1',
        httpClient: MockClient((request) async {
          requests.add(request);
          if (request.method == 'POST') {
            return _json({
              'data': {
                'id': 42,
                'title': 'Flutter Engineer',
                'slug': 'flutter-engineer',
                'description': 'Build Flutter apps',
                'location': 'Phnom Penh',
                'job_type': 'full_time',
                'experience_level': 'junior',
                'status': 'draft',
              },
            }, statusCode: 201);
          }
          return _json({'message': 'Saved.'});
        }),
      )..setToken('employer-token');
      final repository = EmployerRepository(api);

      final job = await repository.createJob({
        'title': 'Flutter Engineer',
        'category_id': 2,
        'description': 'Build Flutter apps',
        'location': 'Phnom Penh',
        'job_type': 'full_time',
        'experience_level': 'junior',
        'status': 'draft',
      });
      await repository.updateJobStatus(job.id, 'published');
      await repository.deleteJob(job.id);

      expect(job.id, 42);
      expect(jsonDecode(requests.first.body)['status'], 'draft');
      expect(requests[1].method, 'PATCH');
      expect(requests[1].url.path, '/api/v1/employer/jobs/42/status');
      expect(jsonDecode(requests[1].body), {'status': 'published'});
      expect(requests.last.method, 'DELETE');
      expect(requests.last.url.path, '/api/v1/employer/jobs/42');
    },
  );
}
