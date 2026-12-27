import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:job_finder_app/main.dart';
import 'package:job_finder_app/core/theme/app_theme.dart';
import 'package:job_finder_app/data/repositories/job_connect_repository.dart';
import 'package:job_finder_app/state/app_scope.dart';
import 'package:job_finder_app/state/app_state.dart';
import 'package:job_finder_app/ui/screens/jobs/home_jobs_screen.dart';
import 'package:job_finder_app/ui/widgets/profile_avatar.dart';

Future<void> pumpMockSeeker(WidgetTester tester) async {
  SharedPreferences.setMockInitialValues({});
  final state = AppState(
    overrideRepository: MockJobConnectRepository(),
    initialDemoMode: true,
  );
  addTearDown(state.dispose);
  await state.initialize();
  final login = state.login(
    email: 'sokha.chan@example.com',
    password: 'password123',
  );
  await tester.pump(const Duration(milliseconds: 300));
  await login;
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
}

void main() {
  testWidgets('profile avatar fallback remains centered while loading', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: ProfileAvatar(
              name: 'Sok Kanika',
              imageUrl:
                  'http://localhost:8000/api/v1/profile-images/avatar.png',
              radius: 29,
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    final avatarCenter = tester.getCenter(find.byType(ProfileAvatar));
    final initialCenter = tester.getCenter(find.text('S'));
    expect((avatarCenter - initialCenter).distance, lessThan(1));
  });

  testWidgets('App opens on the JobConnect Cambodia login screen', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'jc_demo_mode': true});
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Image &&
            widget.image is AssetImage &&
            (widget.image as AssetImage).assetName ==
                'assets/images/jobconnect_logo.png',
      ),
      findsOneWidget,
    );
    expect(find.text('Sign In'), findsOneWidget);
    expect(find.text('Browse as guest'), findsOneWidget);
    expect(find.byIcon(Icons.alternate_email_rounded), findsOneWidget);
    expect(find.text('Forgot Password?'), findsOneWidget);
    expect(find.text('Quick Sign In (Demo Seeker)'), findsNothing);
  });

  testWidgets('CV completion card opens the resume manager', (tester) async {
    await pumpMockSeeker(tester);

    final cvPrompt = find.text('A stronger CV brings better job chances');
    await tester.ensureVisible(cvPrompt);
    await tester.tap(cvPrompt);
    await tester.pumpAndSettle();

    expect(find.text('My resume'), findsOneWidget);
    expect(find.text('Upload resume'), findsOneWidget);
  });

  testWidgets('Demo seeker can browse jobs and open job details', (
    tester,
  ) async {
    await pumpMockSeeker(tester);

    expect(find.byType(HomeJobsScreen), findsOneWidget);
    expect(find.text('JobConnect Cambodia'), findsOneWidget);
    expect(find.text('All jobs'), findsOneWidget);

    await tester.tap(find.text('Talent'));
    await tester.pumpAndSettle();
    expect(find.text('Talent directory'), findsOneWidget);
    expect(find.text('Connect to view registered candidates'), findsOneWidget);

    await tester.tap(find.text('Jobs'));
    await tester.pumpAndSettle();
    final jobTitle = find.text('Junior Flutter Mobile Developer');
    await tester.ensureVisible(jobTitle);
    await tester.tap(jobTitle);
    await tester.pumpAndSettle();

    expect(find.text('Job detail'), findsOneWidget);
    expect(find.text('Overview'), findsOneWidget);
    expect(find.text('Description'), findsOneWidget);
    expect(find.text('Company'), findsOneWidget);
    expect(find.text('Already applied'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Chats'));
    await tester.pumpAndSettle();
    expect(
      find.descendant(of: find.byType(AppBar), matching: find.text('Chats')),
      findsOneWidget,
    );

    await tester.tap(find.text('Account'));
    await tester.pumpAndSettle();
    expect(find.text('Account'), findsWidgets);
    expect(find.text('Employer tools'), findsOneWidget);

    await tester.tap(find.text('View'));
    await tester.pumpAndSettle();
    expect(find.text('Personal info'), findsOneWidget);
    expect(find.text('Preferred jobs'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Contact info'),
      400,
      scrollable: find
          .descendant(
            of: find.byType(ListView).last,
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();
    expect(find.text('Contact info'), findsOneWidget);
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Personal information saved.'), findsOneWidget);
  });
}
