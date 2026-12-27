import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:job_finder_app/core/network/api_client.dart';
import 'package:job_finder_app/core/theme/app_theme.dart';
import 'package:job_finder_app/core/utils/contact_links.dart';
import 'package:job_finder_app/data/models/user_model.dart';
import 'package:job_finder_app/l10n/app_localizations.dart';
import 'package:job_finder_app/state/app_scope.dart';
import 'package:job_finder_app/state/app_state.dart';
import 'package:job_finder_app/ui/screens/account/personal_info_screen.dart';
import 'package:job_finder_app/ui/screens/talent/talent_detail_screen.dart';
import 'package:job_finder_app/ui/screens/talent/talent_screen.dart';
import 'package:job_finder_app/ui/widgets/profile_avatar.dart';

class _ViewerState extends AppState {
  _ViewerState(ApiClient client, this.role, this.viewerId, this.shareContacts)
    : super(apiClient: client);

  final String role;
  final int viewerId;
  final bool shareContacts;

  @override
  JobSeekerProfileModel get profile => JobSeekerProfileModel(
    id: 10,
    userId: viewerId,
    phone: '012 345 678',
    telegram: '@sophea',
    sharePhone: shareContacts,
    shareTelegram: shareContacts,
  );

  @override
  UserModel get currentUser => UserModel(
    id: viewerId,
    name: 'Member',
    email: 'member@example.test',
    role: role,
  );
}

const _profile = {
  'headline': 'Graphic Design',
  'location': 'Phnom Penh',
  'employment_type': 'full_time',
  'availability': 'within_1_month',
  'expected_salary_min': 300,
  'expected_salary_max': 400,
  'experience_years': 5,
  'gender': 'prefer_not_to_say',
  'age': 26,
  'education': 'Bachelor',
  'languages': ['English - Beginner'],
};

Future<List<http.Request>> _open(
  WidgetTester tester,
  Widget home, {
  Map<String, dynamic>? profile = _profile,
  Map<String, String>? contact,
  String role = 'employer',
  int viewerId = 1,
  bool shareContacts = false,
  Size size = const Size(390, 844),
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final requests = <http.Request>[];
  final candidate = {
    'id': 42,
    'name': 'Dara',
    'is_active': true,
    'profile': profile,
  };
  final api = ApiClient(
    baseUrl: 'https://example.test/api/v1',
    httpClient: MockClient((request) async {
      requests.add(request);
      if (request.url.path == '/api/v1/seeker/profile' &&
          request.method == 'PUT') {
        return http.Response(
          jsonEncode({
            'user': {'id': viewerId, 'name': 'Member', 'role': role},
            'profile': jsonDecode(request.body),
          }),
          200,
        );
      }
      final data = switch (request.url.path) {
        '/api/v1/talents' => [candidate],
        '/api/v1/talents/42' => {...candidate, 'contact': ?contact},
        '/api/v1/messages/42' => [],
        _ => fail('Unexpected request to ${request.url.path}'),
      };
      return http.Response.bytes(
        utf8.encode(jsonEncode({'data': data})),
        200,
        headers: {'content-type': 'application/json'},
      );
    }),
  )..setToken('example-token');
  final state = _ViewerState(api, role, viewerId, shareContacts);
  addTearDown(state.dispose);
  await tester.pumpWidget(
    AppScope(
      state: state,
      child: MaterialApp(theme: AppTheme.lightTheme, home: home),
    ),
  );
  await tester.pumpAndSettle();
  return requests;
}

void main() {
  test('only phone numbers and Telegram usernames can launch externally', () {
    expect(ContactLinks.phone('012 345-678').toString(), 'tel:012345678');
    expect(ContactLinks.telegram('@sophea').toString(), 'https://t.me/sophea');
    expect(ContactLinks.phone('*123#'), isNull);
    expect(ContactLinks.phone('123456,123'), isNull);
    expect(ContactLinks.telegram('https://other.test/sophea'), isNull);
    expect(ContactLinks.telegram('https://t.me/sophea?redirect=other'), isNull);
  });

  testWidgets(
    'job seekers can share one contact method while keeping the other private',
    (tester) async {
      final requests = await _open(
        tester,
        const PersonalInfoScreen(),
        role: 'job_seeker',
        size: const Size(390, 844),
      );
      await tester.scrollUntilVisible(
        find.text('Share Telegram'),
        500,
        scrollable: find
            .descendant(
              of: find.byType(ListView),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.pumpAndSettle();
      expect(find.text('Private. Members can ask in chat.'), findsNWidgets(2));
      await tester.tap(find.text('Share Telegram'));
      await tester.pumpAndSettle();
      expect(find.text('Private. Members can ask in chat.'), findsOneWidget);
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      final payload = jsonDecode(requests.single.body);
      expect(payload['share_phone'], isFalse);
      expect(payload['share_telegram'], isTrue);
      expect(payload['telegram'], '@sophea');
      expect(find.text('Personal information saved.'), findsOneWidget);
    },
  );

  testWidgets(
    'replacing a shared contact requires a fresh opt-in for that method',
    (tester) async {
      final requests = await _open(
        tester,
        const PersonalInfoScreen(),
        role: 'job_seeker',
        shareContacts: true,
      );
      await tester.scrollUntilVisible(
        find.text('Share Telegram'),
        500,
        scrollable: find
            .descendant(
              of: find.byType(ListView),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      final phone = find.widgetWithText(TextFormField, 'Mobile number');
      final telegram = find.widgetWithText(TextFormField, 'Telegram');
      await tester.enterText(phone, '098765432');
      await tester.pumpAndSettle();
      expect(find.text('Private. Members can ask in chat.'), findsOneWidget);
      await tester.enterText(telegram, '@newname');
      await tester.pumpAndSettle();
      expect(find.text('Private. Members can ask in chat.'), findsNWidgets(2));
      await tester.ensureVisible(find.text('Share phone number'));
      await tester.tap(find.text('Share phone number'));
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      final payload = jsonDecode(requests.single.body);
      expect(payload['phone'], '098765432');
      expect(payload['share_phone'], isTrue);
      expect(payload['telegram'], '@newname');
      expect(payload['share_telegram'], isFalse);
    },
  );

  testWidgets(
    'job seekers can use shared contacts and open chat from the directory',
    (tester) async {
      final opened = <String>[];
      const launcher = MethodChannel('plugins.flutter.io/url_launcher');
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(launcher, (call) async {
        expect(call.method, 'launch');
        opened.add(call.arguments['url'] as String);
        return true;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(launcher, null));
      final requests = await _open(
        tester,
        const TalentScreen(),
        role: 'job_seeker',
        size: const Size(720, 960),
        contact: {
          'phone': '+855 12 345 678',
          'telegram': 'https://t.me/sophea',
        },
      );
      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();
      for (final button in ['Telegram', 'Call', 'Contact now']) {
        await tester.tap(find.text(button));
        await tester.pumpAndSettle();
      }
      expect(opened, ['https://t.me/sophea', 'tel:+85512345678']);
      expect(requests.last.url.path, '/api/v1/messages/42');
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        isEmpty,
      );
      expect(requests.every((r) => r.method == 'GET'), isTrue);
    },
  );

  testWidgets(
    'viewing your own contact buttons does not start a conversation',
    (tester) async {
      final requests = await _open(
        tester,
        const TalentDetailScreen(candidateId: 42),
        role: 'job_seeker',
        viewerId: 42,
      );
      await tester.tap(find.text('Contact now'));
      await tester.pumpAndSettle();
      expect(find.text('Edit profile'), findsOneWidget);
      expect(requests, hasLength(1));
    },
  );

  testWidgets(
    'profile uses the directory layout and keeps the ID menu on small phones',
    (tester) async {
      await _open(
        tester,
        const TalentDetailScreen(candidateId: 42),
        size: const Size(320, 640),
        profile: {
          ..._profile,
          'location': 'Phnom Penh',
          'education': 'Bachelor of Computer Science and Engineering',
          'skills': ['Mobile application development', 'Design'],
        },
      );
      expect(find.text('Candidate profile'), findsOneWidget);
      expect(find.text('Expected salary'), findsOneWidget);
      expect(find.text('Within one month'), findsOneWidget);
      expect(find.text('Gender'), findsNothing);
      expect(find.text('Contact now'), findsOneWidget);
      expect(
        tester.getRect(find.byType(ProfileAvatar)).right,
        lessThan(tester.getTopLeft(find.text('Dara')).dx),
      );
      final salary = find.text(r'$300–$400/month');
      expect(tester.widget<Text>(salary).style?.color, AppTheme.primary);
      expect(
        find.ancestor(of: salary, matching: find.byType(Card)),
        findsOneWidget,
      );
      await tester.tap(find.byTooltip('More options'));
      await tester.pumpAndSettle();
      expect(find.text('Copy profile ID'), findsOneWidget);
    },
  );

  testWidgets(
    'directory Profile opens the chosen candidate and all contact actions leave sending to the employer',
    (tester) async {
      final requests = await _open(
        tester,
        const TalentScreen(),
        size: const Size(720, 960),
      );
      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();
      expect(requests.last.url.path, '/api/v1/talents/42');
      expect(find.text('Dara'), findsOneWidget);
      expect(find.text(r'$300–$400/month'), findsOneWidget);
      expect(find.text('26 yrs'), findsOneWidget);
      expect(find.text('prefer_not_to_say'), findsNothing);
      expect(find.text('English'), findsOneWidget);
      expect(find.text('Beginner'), findsOneWidget);
      expect(find.text('No work experience yet'), findsOneWidget);

      for (final (button, snippet) in [
        (find.byTooltip('Request Telegram'), 'Telegram'),
        (find.byTooltip('Request a call'), 'phone'),
        (find.text('Contact now'), ''),
      ]) {
        await tester.tap(button);
        await tester.pumpAndSettle();
        expect(requests.last.url.path, '/api/v1/messages/42');
        final field = tester.widget<TextField>(find.byType(TextField));
        expect(
          field.controller!.text,
          snippet.isEmpty ? isEmpty : contains(snippet),
        );
        await tester.pageBack();
        await tester.pumpAndSettle();
      }
      expect(requests.every((request) => request.method == 'GET'), isTrue);
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(find.text('Talent directory'), findsOneWidget);
    },
  );

  testWidgets('tabs reveal long sections above the fixed contact actions', (
    tester,
  ) async {
    await _open(
      tester,
      const TalentDetailScreen(candidateId: 42),
      profile: {
        ..._profile,
        'bio': 'A long candidate biography. ' * 8,
        'skills': ['Design', 'Illustration'],
        'certificates': ['Graphic design certificate'],
        'languages': ['English - Beginner', 'Khmer - Native', 'Thai'],
        'work_experience': List.generate(
          8,
          (i) => 'Designer at Studio $i (2020–2021)',
        ),
      },
    );
    final button = find.text('Contact now');
    final initialPosition = tester.getCenter(button);
    for (final section in [
      'Work Experience',
      'Education & Skill',
      'Personal Info',
    ]) {
      final tab = find.text(section).first;
      final title = find.text(section).last;
      await tester.tap(tab);
      await tester.pumpAndSettle();
      expect(
        tester.getTopLeft(title).dy,
        greaterThan(tester.getBottomLeft(tab).dy),
      );
      expect(
        tester.getBottomLeft(title).dy,
        lessThan(tester.getTopLeft(button).dy),
      );
      expect(tester.getCenter(button), initialPosition);
    }
    expect(find.text('Designer'), findsNWidgets(8));
    expect(find.text('Level not specified'), findsOneWidget);
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -250));
    await tester.pumpAndSettle();
    expect(tester.getCenter(button), initialPosition);
  });

  testWidgets(
    'sparse profiles on narrow screens offer private chat requests in Khmer',
    (tester) async {
      AppLocalizations.language.value = 'km';
      addTearDown(() => AppLocalizations.language.value = 'en');
      await _open(
        tester,
        const TalentDetailScreen(candidateId: 42),
        profile: null,
        size: const Size(320, 640),
      );
      expect(find.text(tr('Negotiable')), findsOneWidget);
      expect(
        find.text(tr('Education and skills have not been added yet.')),
        findsOneWidget,
      );
      expect(find.text(tr('Contact now')), findsOneWidget);
      expect(find.byTooltip(tr('Request a call')), findsOneWidget);
      expect(find.byTooltip(tr('Request Telegram')), findsOneWidget);
      await tester.tap(find.text(tr('Work Experience')).first);
      await tester.pumpAndSettle();
      expect(find.text(tr('No work experience yet')), findsOneWidget);
    },
  );
}
