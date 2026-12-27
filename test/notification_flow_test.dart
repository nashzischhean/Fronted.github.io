import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:job_finder_app/data/repositories/job_connect_repository.dart';
import 'package:job_finder_app/state/app_scope.dart';
import 'package:job_finder_app/state/app_state.dart';
import 'package:job_finder_app/ui/screens/notifications/notifications_screen.dart';

class FailingReadRepository extends MockJobConnectRepository {
  @override
  Future<void> markAllNotificationsRead() async {
    throw Exception('Server unavailable');
  }
}

void main() {
  testWidgets('keeps notifications unread when the server cannot save', (
    tester,
  ) async {
    final state = AppState(
      overrideRepository: FailingReadRepository(),
      initialDemoMode: true,
    );
    addTearDown(state.dispose);
    await state.loadNotifications();
    await tester.pumpWidget(
      AppScope(
        state: state,
        child: const MaterialApp(home: NotificationsScreen()),
      ),
    );
    await tester.pump();
    await tester.pump();
    expect(state.unreadNotificationsCount, 2);
    expect(find.byType(SnackBar), findsOneWidget);
  });

  testWidgets('application notification can be opened and both pages closed', (
    tester,
  ) async {
    final state = AppState(
      overrideRepository: MockJobConnectRepository(),
      initialDemoMode: true,
    );
    addTearDown(state.dispose);
    await tester.runAsync(
      () => state.login(email: 'demo@example.com', password: 'password'),
    );
    await tester.pumpWidget(
      AppScope(
        state: state,
        child: MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => const NotificationsScreen(),
                  ),
                ),
                child: const Text('Open notifications'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open notifications'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Application Shortlisted!'));
    await tester.pumpAndSettle();
    expect(find.text('Status: shortlisted'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('opening notifications clears the badge and keeps items', (
    tester,
  ) async {
    final state = AppState(
      overrideRepository: MockJobConnectRepository(),
      initialDemoMode: true,
    );
    addTearDown(state.dispose);
    await state.loadNotifications();
    await state.loadConversations();
    expect(state.unreadNotificationsCount, 2);

    await tester.pumpWidget(
      AppScope(
        state: state,
        child: const MaterialApp(home: NotificationsScreen()),
      ),
    );
    await tester.pumpAndSettle();
    expect(state.unreadNotificationsCount, 0);
    expect(state.notifications, hasLength(2));
    await tester.tap(find.text('New message from MekongTech HR'));
    await tester.pumpAndSettle();
    expect(state.unreadNotificationsCount, 0);
    expect(
      find.text('Send a message to start the conversation.'),
      findsNothing,
    );
    await tester.pageBack();
    await tester.pumpAndSettle();
    await state.loadNotifications();
    await tester.pump();
    expect(find.text('New message from MekongTech HR'), findsOneWidget);
    expect(state.notifications.firstWhere((n) => n.id == 2).isRead, isTrue);
    expect(state.unreadNotificationsCount, 0);
  });
}
