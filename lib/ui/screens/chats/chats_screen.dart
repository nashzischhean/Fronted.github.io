import 'dart:async';

import 'package:flutter/material.dart';
import 'package:job_finder_app/l10n/app_localizations.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/message_model.dart';
import '../../../data/models/user_model.dart';
import '../../../state/app_scope.dart';
import '../../widgets/profile_avatar.dart';
import '../admin/admin_chats_screen.dart';

class ChatsScreen extends StatelessWidget {
  const ChatsScreen({super.key});

  static Future<void> openConversation(
    BuildContext context,
    UserModel peer, {
    String? draft,
  }) async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute<void>(
        builder: (_) => _ConversationScreen(
          conversation: ConversationModel(peerUser: peer),
          draft: draft,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    if (state.currentUser?.role == 'admin') return const AdminChatsScreen();

    return Scaffold(
      appBar: AppBar(title: Text(tr('Chats'))),
      body: RefreshIndicator(
        onRefresh: state.loadConversations,
        child: state.conversations.isEmpty
            ? ListView(
                children: [
                  SizedBox(height: 180),
                  Icon(
                    Icons.chat_bubble_outline_rounded,
                    size: 44,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                  SizedBox(height: 14),
                  Center(
                    child: Text(
                      tr('Your conversations will appear here'),
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              )
            : ListView.separated(
                padding: EdgeInsets.fromLTRB(16, 8, 16, 20),
                itemCount: state.conversations.length,
                separatorBuilder: (_, _) => SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final conversation = state.conversations[index];
                  final name = conversation.peerUser.name;
                  return Card(
                    child: ListTile(
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 4,
                      ),
                      leading: ProfileAvatar(
                        name: name,
                        imageUrl: conversation.peerUser.avatarUrl,
                        backgroundColor: AppTheme.primary.withValues(
                          alpha: 0.18,
                        ),
                      ),
                      title: Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(
                        conversation.lastMessage?.body ??
                            conversation.job?.title ??
                            'Start a conversation',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                      trailing: conversation.unreadCount == 0
                          ? Icon(
                              Icons.chevron_right,
                              color: Theme.of(
                                context,
                              ).colorScheme.onSurfaceVariant,
                            )
                          : CircleAvatar(
                              radius: 11,
                              backgroundColor: AppTheme.primary,
                              child: Text(
                                '${conversation.unreadCount}',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) =>
                              _ConversationScreen(conversation: conversation),
                        ),
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }
}

class _ConversationScreen extends StatefulWidget {
  const _ConversationScreen({required this.conversation, this.draft});

  final ConversationModel conversation;
  final String? draft;

  @override
  State<_ConversationScreen> createState() => _ConversationScreenState();
}

class _ConversationScreenState extends State<_ConversationScreen> {
  late final _messageController = TextEditingController(text: widget.draft);
  List<MessageModel> _messages = const [];
  bool _loadingMessages = true;
  Object? _loadError;
  int _messagesRevision = 0;
  int? _pendingMessageId;
  bool _didLoadMessages = false;
  bool _isSending = false;
  bool _isRefreshing = false;
  Timer? _updatesTimer;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_didLoadMessages) {
      _didLoadMessages = true;
      final cached = AppScope.of(
        context,
      ).cachedMessages(widget.conversation.peerUser.id);
      if (cached != null) {
        _messages = cached;
        _loadingMessages = false;
      }
      _refreshMessages(initial: true);
      _updatesTimer = Timer.periodic(
        const Duration(seconds: 3),
        (_) => _refreshMessages(),
      );
    }
  }

  @override
  void dispose() {
    _updatesTimer?.cancel();
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _refreshMessages({bool initial = false}) async {
    if (!mounted ||
        _isRefreshing ||
        _isSending ||
        (!initial && !(ModalRoute.of(context)?.isCurrent ?? false))) {
      return;
    }
    _isRefreshing = true;
    final revision = _messagesRevision;
    try {
      final messages = await AppScope.of(context).loadMessages(
        widget.conversation.peerUser.id,
        jobId: widget.conversation.job?.id,
      );
      if (mounted && revision == _messagesRevision) {
        setState(() {
          _messages = messages;
          _loadingMessages = false;
          _loadError = null;
        });
      }
    } catch (error) {
      if (mounted && initial && _loadingMessages) {
        setState(() {
          _loadingMessages = false;
          _loadError = error;
        });
      } else if (mounted && !initial) {
        // Leave the existing thread visible; the next refresh will retry.
      }
    } finally {
      _isRefreshing = false;
    }
  }

  Future<void> _sendMessage() async {
    final body = _messageController.text.trim();
    if (body.isEmpty || _isSending || _loadingMessages || _loadError != null) {
      return;
    }

    final state = AppScope.of(context);
    final pendingId = -DateTime.now().microsecondsSinceEpoch;
    final pending = MessageModel(
      id: pendingId,
      senderId: state.currentUser?.id ?? 0,
      receiverId: widget.conversation.peerUser.id,
      body: body,
      createdAt: DateTime.now(),
    );
    _messageController.clear();
    setState(() {
      _isSending = true;
      _messagesRevision++;
      _pendingMessageId = pendingId;
      _messages = [..._messages, pending];
    });
    try {
      final sent = await state.sendMessage(
        receiverId: widget.conversation.peerUser.id,
        jobId: widget.conversation.job?.id,
        body: body,
      );
      if (!mounted) return;
      setState(() {
        _messages = _messages
            .map((message) => message.id == pendingId ? sent : message)
            .toList();
        _pendingMessageId = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _messages = _messages
            .where((message) => message.id != pendingId)
            .toList();
        _pendingMessageId = null;
      });
      final draft = _messageController.text;
      _messageController.text = draft.isEmpty ? body : '$body\n$draft';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error is ApiException
                ? error.friendlyMessage
                : tr('Could not send message: $error'),
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isSending = false);
        _refreshMessages();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    return Scaffold(
      appBar: AppBar(
        actions: [
          IconButton(
            tooltip: tr('Refresh'),
            icon: const Icon(Icons.refresh),
            onPressed: () => _refreshMessages(initial: _loadError != null),
          ),
        ],
        title: Row(
          children: [
            ProfileAvatar(
              name: widget.conversation.peerUser.name,
              imageUrl: widget.conversation.peerUser.avatarUrl,
              radius: 17,
              backgroundColor: AppTheme.primary.withValues(alpha: 0.18),
            ),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                widget.conversation.peerUser.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        titleTextStyle: TextStyle(
          color: Theme.of(context).colorScheme.onSurface,
          fontSize: 16,
          fontWeight: FontWeight.w700,
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: _loadingMessages
                ? const Center(child: CircularProgressIndicator())
                : _loadError != null
                ? Center(
                    child: Text(
                      tr('Could not load messages: $_loadError'),
                      textAlign: TextAlign.center,
                    ),
                  )
                : _messages.isEmpty
                ? Center(
                    child: Text(
                      tr('Send a message to start the conversation.'),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _messages.length,
                    itemBuilder: (context, index) {
                      final message = _messages[index];
                      final isMe =
                          message.senderId == state.currentUser?.id ||
                          message.id == _pendingMessageId;
                      return Align(
                        alignment: isMe
                            ? Alignment.centerRight
                            : Alignment.centerLeft,
                        child: Container(
                          constraints: BoxConstraints(
                            maxWidth: MediaQuery.sizeOf(context).width * 0.78,
                          ),
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: isMe
                                ? AppTheme.primary
                                : Theme.of(context).colorScheme.surface,
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Flexible(
                                child: Text(
                                  message.body,
                                  style: TextStyle(
                                    color: isMe
                                        ? Colors.white
                                        : Theme.of(
                                            context,
                                          ).colorScheme.onSurface,
                                  ),
                                ),
                              ),
                              if (message.id == _pendingMessageId) ...[
                                const SizedBox(width: 6),
                                const Icon(
                                  Icons.access_time,
                                  size: 14,
                                  color: Colors.white70,
                                ),
                              ],
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: EdgeInsets.fromLTRB(14, 8, 14, 10),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _messageController,
                      minLines: 1,
                      maxLines: 4,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _sendMessage(),
                      decoration: InputDecoration(
                        hintText: tr('Write a message'),
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: 8),
                  IconButton.filled(
                    onPressed:
                        _isSending || _loadingMessages || _loadError != null
                        ? null
                        : _sendMessage,
                    tooltip: tr('Send message'),
                    icon: _isSending
                        ? SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Icon(Icons.send_rounded),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
