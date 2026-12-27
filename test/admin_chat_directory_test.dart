import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:job_finder_app/core/network/api_client.dart';
import 'package:job_finder_app/state/app_scope.dart';
import 'package:job_finder_app/state/app_state.dart';
import 'package:job_finder_app/ui/screens/admin/admin_chats_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

http.Response reply(Map<String, dynamic> data) => http.Response(
  jsonEncode(data),
  200,
  headers: {'content-type': 'application/json'},
);

void main() {
  testWidgets(
    'admin opens profiles, switches roles, searches and starts chat',
    (tester) async {
      tester.view.physicalSize = const Size(320, 700);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      SharedPreferences.setMockInitialValues({'jc_auth_token': 'token'});
      final requests = <Uri>[];
      Map<String, dynamic>? sentMessage;
      final api = ApiClient(
        baseUrl: 'https://example.test/api/v1',
        httpClient: MockClient((request) async {
          final path = request.url.path;
          if (path.endsWith('/auth/me')) {
            return reply({
              'user': {'id': 1, 'name': 'Admin', 'role': 'admin'},
            });
          }
          if (path.endsWith('/admin/users')) {
            requests.add(request.url);
            final seeker = request.url.queryParameters['role'] == 'job_seeker';
            return reply({
              'current_page': 1,
              'last_page': 1,
              'data': [
                {
                  'id': seeker ? 3 : 2,
                  'name': seeker ? 'Dara Seeker' : 'Sophea Employer',
                  'email': 'user@example.test',
                  'role': seeker ? 'job_seeker' : 'employer',
                  'status': 'active',
                },
              ],
            });
          }
          if (path.endsWith('/admin/users/2')) {
            return reply({
              'data': {
                'id': 2,
                'name': 'Sophea Employer',
                'email': 'user@example.test',
                'role': 'employer',
                'status': 'active',
                'company': {
                  'name': 'Studio Mekong',
                  'industry': 'Technology',
                  'is_verified': true,
                },
              },
            });
          }
          if (path.endsWith('/admin/users/3')) {
            return reply({
              'data': {
                'id': 3,
                'name': 'Dara Seeker',
                'email': 'user@example.test',
                'role': 'job_seeker',
                'status': 'active',
                'seeker_profile': {'phone': '012345678', 'location': 'Kampot'},
              },
            });
          }
          if (path.endsWith('/messages') && request.method == 'POST') {
            sentMessage = jsonDecode(request.body) as Map<String, dynamic>;
            return reply({
              'data': {
                'id': 10,
                'sender_id': 1,
                'receiver_id': 3,
                'body': sentMessage!['body'],
              },
            });
          }
          if (path.endsWith('/messages/3')) {
            return reply({
              'data': [
                if (sentMessage != null)
                  {
                    'id': 10,
                    'sender_id': 1,
                    'receiver_id': 3,
                    'body': sentMessage!['body'],
                  },
              ],
            });
          }
          if (path.endsWith('/messages/conversations')) {
            return reply({'data': []});
          }
          fail('Unexpected request $path');
        }),
      );
      final state = AppState(apiClient: api);
      addTearDown(state.dispose);
      await state.initialize();
      await tester.pumpWidget(
        AppScope(
          state: state,
          child: const MaterialApp(home: AdminChatsScreen()),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Sophea Employer'), findsOneWidget);
      await tester.tap(find.text('Sophea Employer'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Studio Mekong'),
        300,
        scrollable: find
            .descendant(
              of: find.byType(ListView).last,
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(find.text('Studio Mekong'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Job Seeker Chat'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Dara Seeker'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('012345678'),
        300,
        scrollable: find
            .descendant(
              of: find.byType(ListView).last,
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(find.text('012345678'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Message'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Send message'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'Hello from admin');
      await tester.tap(find.byTooltip('Send message'));
      await tester.pumpAndSettle();
      expect(sentMessage?['receiver_id'], 3);
      expect(find.text('Hello from admin'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Employer Chat'));
      await tester.pumpAndSettle();
      expect(requests.length, 2);
      await tester.enterText(find.byType(TextField), 'Sophea');
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      expect(requests.last.queryParameters['q'], 'Sophea');
    },
  );
}
