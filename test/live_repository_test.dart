import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:job_finder_app/core/network/api_client.dart';
import 'package:job_finder_app/data/models/user_model.dart';
import 'package:job_finder_app/data/models/message_model.dart';
import 'package:job_finder_app/data/repositories/job_connect_repository.dart';

http.Response _jsonResponse(Map<String, dynamic> body, {int statusCode = 200}) {
  return http.Response(
    jsonEncode(body),
    statusCode,
    headers: {'content-type': 'application/json'},
  );
}

void main() {
  group('LiveJobConnectRepository API contract', () {
    test(
      'loads every notification page, including older unread items',
      () async {
        final pages = <String?>[];
        final repository = LiveJobConnectRepository(
          ApiClient(
            baseUrl: 'https://example.test/api/v1',
            httpClient: MockClient((request) async {
              final page = request.url.queryParameters['page'];
              pages.add(page);
              return _jsonResponse({
                'notifications': {
                  'last_page': 2,
                  'data': [
                    {
                      'id': page == '1' ? 1 : 2,
                      'user_id': 12,
                      'title': 'Alert',
                      'read_at': page == '1' ? '2026-01-01T00:00:00Z' : null,
                    },
                  ],
                },
              });
            }),
          ),
        );
        final notifications = await repository.fetchNotifications();
        expect(pages, ['1', '2']);
        expect(notifications.map((n) => n.isRead), [true, false]);
      },
    );

    test('parses profile photos on chat peer records', () {
      final conversation = ConversationModel.fromJson({
        'user': {
          'id': 42,
          'name': 'Sophea Lim',
          'email': 'sophea@example.kh',
          'role': 'job_seeker',
          'seeker_profile': {
            'avatar_url': 'https://example.test/avatars/sophea.png',
          },
        },
      });

      expect(
        conversation.peerUser.avatarUrl,
        'https://example.test/avatars/sophea.png',
      );
    });

    test(
      'registers job seekers and reads their profile using Laravel responses',
      () async {
        final requests = <http.Request>[];
        final api = ApiClient(
          baseUrl: 'https://example.test/api/v1',
          httpClient: MockClient((request) async {
            requests.add(request);
            if (request.url.path.endsWith('/auth/register')) {
              return _jsonResponse({
                'token': 'sanctum-token',
                'user': {
                  'id': 12,
                  'name': 'Sophea Lim',
                  'email': 'sophea@example.kh',
                  'role': 'job_seeker',
                  'status': 'active',
                  'seeker_profile': {
                    'id': 5,
                    'user_id': 12,
                    'phone': '+85512345678',
                    'location': 'Phnom Penh',
                  },
                },
              }, statusCode: 201);
            }
            if (request.url.path.endsWith('/seeker/profile')) {
              return _jsonResponse({
                'user': {
                  'id': 12,
                  'name': 'Sophea Lim',
                  'email': 'sophea@example.kh',
                  'role': 'job_seeker',
                  'status': 'active',
                },
                'profile': {'id': 5, 'user_id': 12, 'location': 'Phnom Penh'},
              });
            }
            return _jsonResponse({'message': 'Not found'}, statusCode: 404);
          }),
        );
        final repository = LiveJobConnectRepository(api);

        final result = await repository.register(
          name: 'Sophea Lim',
          email: 'sophea@example.kh',
          password: 'password123',
          passwordConfirmation: 'password123',
        );
        final profile = await repository.fetchProfile();

        expect(result.token, 'sanctum-token');
        expect(api.token, 'sanctum-token');
        expect(result.user.id, 12);
        expect(result.profile?.location, 'Phnom Penh');
        expect(result.profile?.phone, '+85512345678');
        expect(profile.user.id, 12);
        expect(profile.profile.location, 'Phnom Penh');
        expect(jsonDecode(requests.first.body)['role'], 'job_seeker');
        expect(requests.last.url.path, '/api/v1/seeker/profile');
      },
    );

    test(
      'parses saved jobs and nested notifications and uses save routes',
      () async {
        final requests = <http.Request>[];
        final api = ApiClient(
          baseUrl: 'https://example.test/api/v1',
          httpClient: MockClient((request) async {
            requests.add(request);
            if (request.url.path.endsWith('/saved-jobs')) {
              return _jsonResponse({
                'data': [
                  {
                    'id': 3,
                    'job': {
                      'id': 41,
                      'title': 'Backend Developer',
                      'slug': 'backend-developer',
                      'description': 'Build APIs',
                      'location': 'Phnom Penh',
                      'job_type': 'full_time',
                      'experience_level': 'senior',
                      'currency': 'KHR',
                      'status': 'published',
                    },
                  },
                ],
              });
            }
            if (request.url.path.endsWith('/notifications')) {
              return _jsonResponse({
                'unread_count': 1,
                'notifications': {
                  'data': [
                    {
                      'id': 8,
                      'user_id': 12,
                      'type': 'application_status_updated',
                      'title': 'Status updated',
                      'body': 'Your application is shortlisted.',
                    },
                  ],
                },
              });
            }
            if (request.url.path.endsWith('/jobs/41/save')) {
              return _jsonResponse({'message': 'ok'});
            }
            if (request.url.path.endsWith('/applications/12/withdraw')) {
              return _jsonResponse({
                'data': {
                  'id': 12,
                  'job_id': 41,
                  'user_id': 7,
                  'status': 'withdrawn',
                },
              });
            }
            return _jsonResponse({'message': 'Not found'}, statusCode: 404);
          }),
        );
        final repository = LiveJobConnectRepository(api);

        final savedJobs = await repository.fetchSavedJobs();
        final notifications = await repository.fetchNotifications();
        await repository.toggleSaveJob(41, currentlySaved: false);
        await repository.toggleSaveJob(41, currentlySaved: true);
        final withdrawn = await repository.withdrawApplication(12);

        expect(savedJobs.single.id, 41);
        expect(savedJobs.single.isSaved, isTrue);
        expect(savedJobs.single.salaryCurrency, 'KHR');
        expect(savedJobs.single.experienceLevel, 'senior');
        expect(notifications.single.id, 8);
        expect(requests[2].method, 'POST');
        expect(requests[2].url.path, '/api/v1/jobs/41/save');
        expect(requests[3].method, 'DELETE');
        expect(requests[3].url.path, '/api/v1/jobs/41/save');
        expect(withdrawn.status, 'withdrawn');
        expect(requests[4].method, 'PATCH');
        expect(requests[4].url.path, '/api/v1/applications/12/withdraw');
      },
    );

    test(
      'downloads private resumes with the authenticated API client',
      () async {
        final pdfBytes = Uint8List.fromList('%PDF-1.7\nresume'.codeUnits);
        late http.Request request;
        final api = ApiClient(
          baseUrl: 'https://example.test/api/v1',
          httpClient: MockClient((incoming) async {
            request = incoming;
            return http.Response.bytes(
              pdfBytes,
              200,
              headers: {'content-type': 'application/pdf'},
            );
          }),
        )..setToken('sanctum-token');
        final repository = LiveJobConnectRepository(api);

        final downloaded = await repository.downloadResume(8);

        expect(request.url.path, '/api/v1/resumes/8/download');
        expect(request.headers['authorization'], 'Bearer sanctum-token');
        expect(downloaded, pdfBytes);
      },
    );

    test('surfaces errors returned by the private resume endpoint', () async {
      final api = ApiClient(
        baseUrl: 'https://example.test/api/v1',
        httpClient: MockClient(
          (_) async => _jsonResponse({
            'message': 'You are not allowed to download this resume.',
          }, statusCode: 403),
        ),
      );
      final repository = LiveJobConnectRepository(api);

      await expectLater(
        repository.downloadResume(8),
        throwsA(
          isA<ApiException>().having(
            (error) => error.statusCode,
            'statusCode',
            403,
          ),
        ),
      );
    });

    test(
      'parses Laravel login response with top-level token and user',
      () async {
        final api = ApiClient(
          baseUrl: 'https://example.test/api/v1',
          httpClient: MockClient((request) async {
            expect(request.url.path, '/api/v1/auth/login');
            return _jsonResponse({
              'token': 'sanctum-token',
              'user': {
                'id': 12,
                'name': 'Sophea Lim',
                'email': 'sophea@example.kh',
                'role': 'job_seeker',
                'status': 'active',
                'seeker_profile': {
                  'id': 5,
                  'user_id': 12,
                  'phone': '+85512345678',
                },
              },
            });
          }),
        );
        final repository = LiveJobConnectRepository(api);

        final result = await repository.login(
          email: 'sophea@example.kh',
          password: 'password123',
        );

        expect(result.token, 'sanctum-token');
        expect(result.user.isActive, isTrue);
        expect(result.profile?.phone, '+85512345678');
        expect(api.token, 'sanctum-token');
      },
    );

    test('sends experience-level job filters to Laravel', () async {
      late Uri requestedUri;
      final api = ApiClient(
        baseUrl: 'https://example.test/api/v1',
        httpClient: MockClient((request) async {
          requestedUri = request.url;
          return _jsonResponse({'data': []});
        }),
      );
      final repository = LiveJobConnectRepository(api);

      await repository.fetchJobs(
        const JobFilterQuery(experienceLevel: 'senior'),
      );

      expect(requestedUri.path, '/api/v1/jobs');
      expect(requestedUri.queryParameters['experience_level'], 'senior');
    });

    test(
      'profile updates include supported personal information fields',
      () async {
        late Map<String, dynamic> updatePayload;
        final api = ApiClient(
          baseUrl: 'https://example.test/api/v1',
          httpClient: MockClient((request) async {
            if (request.method == 'PUT') {
              updatePayload = jsonDecode(request.body) as Map<String, dynamic>;
              return _jsonResponse({
                'user': {
                  'id': 12,
                  'name': 'Sophea Updated',
                  'email': 'sophea@example.kh',
                  'role': 'job_seeker',
                  'status': 'active',
                },
                'profile': {
                  'id': 5,
                  'user_id': 12,
                  'gender': 'female',
                  'birth_year': 2000,
                  'location': 'Phnom Penh',
                  'telegram': '@sophea',
                  'share_phone': false,
                  'share_telegram': true,
                  'preferred_categories': [3],
                },
              });
            }
            return _jsonResponse({'message': 'Not found'}, statusCode: 404);
          }),
        );
        final repository = LiveJobConnectRepository(api);

        final updated = await repository.updateProfile(
          name: 'Sophea Updated',
          profile: const JobSeekerProfileModel(
            id: 5,
            userId: 12,
            dateOfBirth: '2000-01-01',
            gender: 'female',
            birthYear: 2000,
            location: 'Phnom Penh',
            telegram: '@sophea',
            shareTelegram: true,
            preferredCategoryIds: [3],
            expectedSalary: 1000,
            portfolioUrl: 'https://example.test',
          ),
        );

        expect(updatePayload['name'], 'Sophea Updated');
        expect(updatePayload['gender'], 'female');
        expect(updatePayload['birth_year'], 2000);
        expect(updatePayload['location'], 'Phnom Penh');
        expect(updatePayload['telegram'], '@sophea');
        expect(updatePayload['share_phone'], isFalse);
        expect(updatePayload['share_telegram'], isTrue);
        expect(updated.profile.sharePhone, isFalse);
        expect(
          updated.profile.copyWith(headline: 'Designer').shareTelegram,
          isTrue,
        );
        expect(updatePayload['preferred_categories'], [3]);
        expect(updated.profile.birthYear, 2000);
        expect(updated.profile.preferredCategoryIds, [3]);
        expect(updatePayload.containsKey('headline'), isTrue);
        expect(updatePayload.containsKey('date_of_birth'), isFalse);
        expect(updatePayload['expected_salary'], 1000);
        expect(updatePayload.containsKey('portfolio_url'), isFalse);
      },
    );

    test(
      'uploads a user photo and parses the updated account and profile',
      () async {
        final api = ApiClient(
          baseUrl: 'https://example.test/api/v1',
          httpClient: MockClient((request) async {
            expect(request.method, 'POST');
            expect(request.url.path, '/api/v1/profile/avatar');
            expect(
              request.headers['content-type'],
              startsWith('multipart/form-data; boundary='),
            );
            return _jsonResponse({
              'user': {
                'id': 12,
                'name': 'Sophea Lim',
                'email': 'sophea@example.kh',
                'role': 'job_seeker',
                'avatar_url': 'https://example.test/storage/avatar.png',
              },
              'profile': {
                'id': 5,
                'user_id': 12,
                'avatar_url': 'https://example.test/storage/avatar.png',
              },
            });
          }),
        );
        final repository = LiveJobConnectRepository(api);

        final result = await repository.uploadAvatar(
          filename: 'avatar.png',
          bytes: Uint8List.fromList([1, 2, 3]),
        );

        expect(
          result.user.avatarUrl,
          'https://example.test/storage/avatar.png',
        );
        expect(result.user.id, 12);
        expect(
          result.profile?.avatarUrl,
          'https://example.test/storage/avatar.png',
        );
      },
    );
  });
}
