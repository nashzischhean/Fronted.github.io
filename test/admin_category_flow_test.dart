import 'dart:convert';

import 'package:device_preview/device_preview.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:job_finder_app/core/network/api_client.dart';
import 'package:job_finder_app/state/app_scope.dart';
import 'package:job_finder_app/state/app_state.dart';
import 'package:job_finder_app/ui/screens/jobs/home_jobs_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

http.Response _json(Map<String, dynamic> body) => http.Response(
  jsonEncode(body),
  200,
  headers: {'content-type': 'application/json'},
);

void main() {
  testWidgets('admin can create, edit, deactivate, and delete categories', (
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

    final categories = <Map<String, dynamic>>[];
    final api = ApiClient(
      baseUrl: 'https://example.test/api/v1',
      httpClient: MockClient((request) async {
        final path = request.url.path;
        if (path == '/api/v1/auth/me') {
          return _json({
            'user': {
              'id': 1,
              'name': 'Platform Admin',
              'email': 'admin@example.test',
              'role': 'admin',
              'status': 'active',
            },
          });
        }
        if (path == '/api/v1/admin/stats') {
          return _json({'data': <String, dynamic>{}});
        }
        if (path == '/api/v1/admin/jobs' || path == '/api/v1/jobs') {
          return _json({'data': []});
        }
        if (path == '/api/v1/messages/conversations') {
          return _json({'data': []});
        }
        if (path == '/api/v1/notifications') {
          return _json({'notifications': {'data': []}});
        }
        if (path == '/api/v1/categories') {
          return _json({'data': categories});
        }
        if (path == '/api/v1/admin/categories') {
          if (request.method == 'GET') return _json({'data': categories});
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          final record = <String, dynamic>{
            'id': categories.length + 1,
            'name': body['name'],
            'slug': (body['name'] as String).toLowerCase().replaceAll(' ', '-'),
            'is_active': true,
          };
          categories.add(record);
          return _json({'data': record});
        }
        final categoryPath = RegExp(r'^/api/v1/admin/categories/(\d+)$')
            .firstMatch(path);
        if (categoryPath != null) {
          final id = int.parse(categoryPath.group(1)!);
          final index = categories.indexWhere((item) => item['id'] == id);
          if (request.method == 'DELETE') {
            categories.removeAt(index);
            return _json({'success': true});
          }
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          categories[index] = {
            ...categories[index],
            ...body,
            if (body.containsKey('is_active'))
              'is_active': body['is_active'],
          };
          return _json({'data': categories[index]});
        }
        fail('Unexpected request: ${request.method} $path');
      }),
    );
    final state = AppState(apiClient: api);
    addTearDown(state.dispose);
    await state.initialize();

    await tester.pumpWidget(
      DevicePreview(
        enabled: true,
        builder: (_) => AppScope(
          state: state,
          child: MaterialApp(
            // ignore: deprecated_member_use
            useInheritedMediaQuery: true,
            builder: DevicePreview.appBuilder,
            home: const HomeJobsScreen(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Admin').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Open navigation menu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Categories').last);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Add category'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'Healthcare');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Healthcare'), findsOneWidget);

    await tester.tap(find.byTooltip('Edit category'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'Health and Care');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Health and Care'), findsOneWidget);

    await tester.tap(find.byType(Switch).last);
    await tester.pumpAndSettle();
    expect(categories.single['is_active'], isFalse);

    await tester.tap(find.byTooltip('Delete category'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirm'));
    await tester.pumpAndSettle();
    expect(categories, isEmpty);
    expect(find.text('No job categories found.'), findsOneWidget);
  });
}
