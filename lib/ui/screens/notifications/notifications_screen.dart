import 'package:flutter/material.dart';
import 'package:job_finder_app/l10n/app_localizations.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../state/app_scope.dart';
import '../../../data/models/notification_model.dart';
import '../chats/chats_screen.dart';
import '../employer/applicants_screen.dart';
import '../jobs/job_detail_screen.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  bool _markedOnOpen = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_markedOnOpen) return;
    _markedOnOpen = true;
    final state = AppScope.of(context);
    if (state.unreadNotificationsCount == 0) return;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      try {
        await state.markAllNotificationsRead();
      } catch (error) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              error is ApiException
                  ? error.friendlyMessage
                  : tr('Could not update notifications: $error'),
            ),
          ),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final notifications = state.notifications;

    Future<void> updateReadState(Future<void> Function() action) async {
      try {
        await action();
      } on ApiException catch (error) {
        if (!context.mounted) return;
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.friendlyMessage)));
      } catch (error) {
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(tr('Could not update notifications: $error'))),
        );
      }
    }

    Future<void> openNotification(NotificationModel notification) async {
      try {
        if (!notification.isRead) {
          await state.markNotificationRead(notification.id);
        }
        if (!context.mounted) return;
        final data = notification.data ?? const <String, dynamic>{};
        int? id(String key) => int.tryParse('${data[key]}');
        final applicationId = id('application_id');
        final senderId = id('sender_id') ?? id('peer_user_id');
        final jobId = id('job_id');
        if (notification.type == 'new_message' && senderId != null) {
          await state.loadConversations();
          if (!context.mounted) return;
          final matches = state.conversations.where(
            (c) => c.peerUser.id == senderId,
          );
          if (matches.isNotEmpty) {
            await ChatsScreen.openConversation(context, matches.first.peerUser);
          } else {
            await Navigator.push(
              context,
              MaterialPageRoute<void>(builder: (_) => const ChatsScreen()),
            );
          }
        } else if (applicationId != null) {
          final application = await state.getNotificationApplication(
            applicationId,
          );
          if (!context.mounted) return;
          if (state.currentUser?.role == 'employer') {
            await Navigator.push(
              context,
              MaterialPageRoute<void>(
                builder: (_) =>
                    ApplicationDetailsScreen(application: application),
              ),
            );
          } else {
            await Navigator.push(
              context,
              MaterialPageRoute<void>(
                builder: (routeContext) => Scaffold(
                  appBar: AppBar(title: Text(tr('Job application'))),
                  body: ListView(
                    padding: const EdgeInsets.all(24),
                    children: [
                      Text(
                        application.job?.title ?? tr('Job application'),
                        style: Theme.of(routeContext).textTheme.headlineSmall,
                      ),
                      const SizedBox(height: 12),
                      Text('${tr('Status')}: ${application.status}'),
                      if (application.employerNotes != null &&
                          application.employerNotes!.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Text(application.employerNotes!),
                      ],
                    ],
                  ),
                ),
              ),
            );
          }
        } else if (jobId != null) {
          final job = await state.getJobDetail(jobId);
          if (!context.mounted) return;
          await Navigator.push(
            context,
            MaterialPageRoute<void>(builder: (_) => JobDetailScreen(job: job)),
          );
        }
      } catch (error) {
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              error is ApiException
                  ? error.friendlyMessage
                  : tr('Could not open notification.'),
            ),
          ),
        );
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(tr('Notifications')),
        actions: [
          TextButton(
            onPressed: notifications.isEmpty
                ? null
                : () => updateReadState(state.markAllNotificationsRead),
            child: Text(tr('Mark all read')),
          ),
        ],
      ),
      body: notifications.isEmpty
          ? Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  tr('You have no notifications.'),
                  textAlign: TextAlign.center,
                ),
              ),
            )
          : RefreshIndicator(
              onRefresh: state.loadNotifications,
              child: ListView.separated(
                padding: EdgeInsets.all(16),
                itemCount: notifications.length,
                separatorBuilder: (_, _) => SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final notification = notifications[index];
                  return Card(
                    child: ListTile(
                      onTap: () => openNotification(notification),
                      leading: CircleAvatar(
                        backgroundColor: notification.isRead
                            ? Theme.of(
                                context,
                              ).colorScheme.surfaceContainerHighest
                            : AppTheme.primary.withValues(alpha: 0.12),
                        child: Icon(
                          Icons.notifications_outlined,
                          color: notification.isRead
                              ? Theme.of(context).colorScheme.onSurfaceVariant
                              : AppTheme.primary,
                        ),
                      ),
                      title: Text(
                        tr(notification.title),
                        style: TextStyle(
                          fontWeight: notification.isRead
                              ? FontWeight.w500
                              : FontWeight.w700,
                        ),
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(height: 4),
                          Text(tr(notification.body)),
                          SizedBox(height: 6),
                          Text(
                            tr(Formatters.relativeTime(notification.createdAt)),
                            style: TextStyle(
                              fontSize: 12,
                              color: Theme.of(
                                context,
                              ).colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
    );
  }
}
