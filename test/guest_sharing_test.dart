import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:job_finder_app/data/models/job_model.dart';
import 'package:job_finder_app/data/repositories/job_connect_repository.dart';
import 'package:job_finder_app/state/app_scope.dart';
import 'package:job_finder_app/state/app_state.dart';
import 'package:job_finder_app/ui/screens/jobs/home_jobs_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PublicJobsRepository extends MockJobConnectRepository {
  static const job = JobModel(
    id: 42,
    title: 'Public designer job',
    slug: 'public-designer-job',
    description: 'Design products.',
    location: 'Phnom Penh',
    jobType: 'full_time',
    experienceLevel: 'junior',
    shareUrl: 'https://jobs.example.com/jobs/42',
  );

  @override
  Future<List<JobModel>> fetchJobs(JobFilterQuery filter) async => [job];

  @override
  Future<JobModel> fetchJobDetail(int jobId) async => job;
}

void main() {
  testWidgets('guests browse, copy a job link, and are prompted to sign in', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    String? copiedText;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copiedText = (call.arguments as Map)['text'] as String?;
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    final state = AppState(
      overrideRepository: PublicJobsRepository(),
      initialDemoMode: true,
    );
    addTearDown(state.dispose);
    await state.initialize();
    state.browseAsGuest();
    await tester.pumpWidget(
      AppScope(
        state: state,
        child: const MaterialApp(home: HomeJobsScreen()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Public designer job'), findsOneWidget);
    await tester.tap(find.byTooltip('Share job'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Copy link'));
    await tester.pumpAndSettle();
    expect(copiedText, 'https://jobs.example.com/jobs/42');
    expect(find.text('Apply now'), findsNothing);
    copiedText = null;
    await tester.tap(find.text('Public designer job'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Share job'));
    await tester.pumpAndSettle();
    expect(find.text('Share job'), findsOneWidget);
    await tester.tap(find.text('Copy link'));
    await tester.pumpAndSettle();
    expect(copiedText, 'https://jobs.example.com/jobs/42');

    await tester.tap(find.text('Apply now'));
    await tester.pumpAndSettle();
    expect(find.text('Sign in to apply'), findsOneWidget);
    expect(state.isAuthenticated, isFalse);
    await tester.tap(find.text('Sign In').last);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextFormField).at(0),
      'user@example.com',
    );
    await tester.enterText(find.byType(TextFormField).at(1), 'password123');
    await tester.tap(find.text('Sign In').last);
    await tester.pumpAndSettle();
    expect(state.isAuthenticated, isTrue);
    expect(find.text('Apply for this position'), findsOneWidget);
  });

  test('a guest cannot submit an application through app state', () async {
    SharedPreferences.setMockInitialValues({});
    final state = AppState(
      overrideRepository: PublicJobsRepository(),
      initialDemoMode: true,
    );
    addTearDown(state.dispose);
    await state.initialize();
    state.browseAsGuest();
    await expectLater(
      state.applyForJob(jobId: 42, resumeId: 1),
      throwsA(isA<Exception>()),
    );
  });
}
