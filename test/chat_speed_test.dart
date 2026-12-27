import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:job_finder_app/data/models/message_model.dart';
import 'package:job_finder_app/data/repositories/job_connect_repository.dart';
import 'package:job_finder_app/state/app_scope.dart';
import 'package:job_finder_app/state/app_state.dart';
import 'package:job_finder_app/ui/screens/chats/chats_screen.dart';

class SlowChatRepository extends MockJobConnectRepository {
  Completer<List<MessageModel>>? delayedFetch;
  Completer<MessageModel>? delayedSend;

  @override
  Future<List<MessageModel>> fetchMessages(int peerUserId, {int? jobId}) =>
      delayedFetch?.future ?? super.fetchMessages(peerUserId, jobId: jobId);

  @override
  Future<MessageModel> sendMessage({
    required int receiverId,
    int? jobId,
    required String body,
  }) =>
      delayedSend?.future ??
      super.sendMessage(receiverId: receiverId, jobId: jobId, body: body);
}

void main() {
  testWidgets(
    'shows pending messages immediately, restores failures and caches the thread',
    (tester) async {
      final repository = SlowChatRepository();
      final state = AppState(
        overrideRepository: repository,
        initialDemoMode: true,
      );
      addTearDown(state.dispose);
      await tester.runAsync(
        () => state.login(email: 'demo@example.com', password: 'password'),
      );
      final peer = state.conversations.first.peerUser;
      await tester.pumpWidget(
        AppScope(
          state: state,
          child: MaterialApp(
            home: Builder(
              builder: (context) => Scaffold(
                body: TextButton(
                  onPressed: () => ChatsScreen.openConversation(context, peer),
                  child: const Text('Open chat'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open chat'));
      await tester.pumpAndSettle();

      repository.delayedSend = Completer<MessageModel>();
      await tester.enterText(find.byType(TextField), 'Fast message');
      await tester.tap(find.byTooltip('Send message'));
      await tester.pump();
      expect(find.text('Fast message'), findsOneWidget);
      expect(find.byIcon(Icons.access_time), findsOneWidget);
      repository.delayedSend!.completeError(Exception('offline'));
      await tester.pump();
      expect(find.byIcon(Icons.access_time), findsNothing);
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        'Fast message',
      );

      repository.delayedSend = Completer<MessageModel>();
      await tester.tap(find.byTooltip('Send message'));
      await tester.pump();
      repository.delayedFetch = Completer<List<MessageModel>>();
      repository.delayedSend!.complete(
        MessageModel(
          id: 12345,
          senderId: state.currentUser!.id,
          receiverId: peer.id,
          body: 'Fast message',
        ),
      );
      await tester.pump();
      expect(find.text('Fast message'), findsOneWidget);
      expect(find.byIcon(Icons.access_time), findsNothing);
      repository.delayedFetch!.complete(state.cachedMessages(peer.id)!);
      await tester.pump();

      await tester.pageBack();
      await tester.pumpAndSettle();
      repository.delayedFetch = Completer<List<MessageModel>>();
      await tester.tap(find.text('Open chat'));
      await tester.pumpAndSettle();
      expect(find.text('Fast message'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      repository.delayedFetch!.complete(state.cachedMessages(peer.id)!);
      await tester.pump();
    },
  );
}
