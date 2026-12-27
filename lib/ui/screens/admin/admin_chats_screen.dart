import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/network/api_client.dart';
import '../../../data/repositories/admin_repository.dart';
import '../../../l10n/app_localizations.dart';
import '../../../state/app_scope.dart';
import '../../widgets/profile_avatar.dart';
import '../chats/chats_screen.dart';
import 'admin_user_profile_screen.dart';

class AdminChatsScreen extends StatefulWidget {
  const AdminChatsScreen({super.key});
  @override
  State<AdminChatsScreen> createState() => _AdminChatsScreenState();
}

class _AdminChatsScreenState extends State<AdminChatsScreen> {
  final _search = TextEditingController();
  final _cache = <String, AdminPage<AdminUserRecord>>{};
  Timer? _debounce;
  String _role = 'employer';
  String _query = '';
  int _page = 1;
  int _requestId = 0;
  AdminPage<AdminUserRecord>? _results;
  String? _error;
  bool _loading = false;
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      _load();
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  Future<void> _load({bool force = false}) async {
    final role = _role;
    final query = _query;
    final page = _page;
    final key = '$role\u0000$query\u0000$page';
    final request = ++_requestId;
    final cached = _cache[key];
    setState(() {
      _results = cached;
      _error = null;
      _loading = cached == null || force;
    });
    if (cached != null && !force) return;
    try {
      final data = await AppScope.of(
        context,
      ).adminRepository.fetchUsers(role: role, query: query, page: page);
      if (!mounted || request != _requestId) return;
      _cache[key] = data;
      setState(() {
        _results = data;
        _loading = false;
      });
    } catch (error) {
      if (!mounted || request != _requestId) return;
      setState(() {
        _loading = false;
        _error = error is ApiException
            ? error.friendlyMessage
            : tr('Could not load accounts.');
      });
    }
  }

  void _applySearch() {
    _debounce?.cancel();
    final value = _search.text.trim();
    if (value == _query) return;
    _query = value;
    _page = 1;
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: Text(tr('Chats'))),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: SizedBox(
              width: double.infinity,
              child: SegmentedButton<String>(
                segments: [
                  ButtonSegment(
                    value: 'employer',
                    label: Text(tr('Employer Chat')),
                    icon: const Icon(Icons.business_outlined),
                  ),
                  ButtonSegment(
                    value: 'job_seeker',
                    label: Text(tr('Job Seeker Chat')),
                    icon: const Icon(Icons.person_outline),
                  ),
                ],
                selected: {_role},
                onSelectionChanged: (values) {
                  if (values.first == _role) return;
                  _debounce?.cancel();
                  _role = values.first;
                  _query = _search.text.trim();
                  _page = 1;
                  _load();
                },
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              controller: _search,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                hintText: tr('Search accounts'),
                suffixIcon: _search.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: tr('Clear search'),
                        onPressed: () {
                          _search.clear();
                          _applySearch();
                          setState(() {});
                        },
                        icon: const Icon(Icons.close),
                      ),
              ),
              onChanged: (_) {
                setState(() {});
                _debounce?.cancel();
                _debounce = Timer(
                  const Duration(milliseconds: 350),
                  _applySearch,
                );
              },
              onSubmitted: (_) => _applySearch(),
            ),
          ),
          if (_loading && _results != null) const LinearProgressIndicator(),
          Expanded(
            child: Builder(
              builder: (context) {
                final data = _results;
                if (data == null && _loading) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (data == null) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _error ?? tr('Could not load accounts.'),
                          textAlign: TextAlign.center,
                        ),
                        TextButton(
                          onPressed: () => _load(force: true),
                          child: Text(tr('Retry')),
                        ),
                      ],
                    ),
                  );
                }
                return RefreshIndicator(
                  onRefresh: () => _load(force: true),
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
                    children: [
                      if (_error != null)
                        ListTile(
                          title: Text(_error!),
                          trailing: TextButton(
                            onPressed: () => _load(force: true),
                            child: Text(tr('Retry')),
                          ),
                        ),
                      if (data.items.isEmpty)
                        Padding(
                          padding: const EdgeInsets.all(32),
                          child: Center(child: Text(tr('No accounts found.'))),
                        ),
                      for (final item in data.items) ...[
                        Card(
                          child: ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 4,
                            ),
                            leading: ProfileAvatar(
                              name: item.user.name,
                              imageUrl: item.user.avatarUrl,
                            ),
                            title: Text(
                              item.user.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            subtitle: Text(
                              item.user.isActive
                                  ? (item.companyName?.isNotEmpty == true
                                        ? item.companyName!
                                        : item.user.email)
                                  : tr('Suspended'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute<void>(
                                builder: (_) =>
                                    AdminUserProfileScreen(record: item),
                              ),
                            ),
                            trailing: IconButton(
                              tooltip: tr('Message'),
                              icon: Badge(
                                isLabelVisible: state.conversations.any(
                                  (c) =>
                                      c.peerUser.id == item.user.id &&
                                      c.unreadCount > 0,
                                ),
                                child: Icon(
                                  Icons.chat_bubble_outline_rounded,
                                  color: colors.primary,
                                ),
                              ),
                              onPressed: () => ChatsScreen.openConversation(
                                context,
                                item.user,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                      ],
                      if (data.lastPage > 1)
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            TextButton(
                              onPressed: !_loading && _page > 1
                                  ? () {
                                      _page--;
                                      _load();
                                    }
                                  : null,
                              child: Text(tr('Previous')),
                            ),
                            Text('${data.currentPage} / ${data.lastPage}'),
                            TextButton(
                              onPressed: !_loading && data.hasMore
                                  ? () {
                                      _page++;
                                      _load();
                                    }
                                  : null,
                              child: Text(tr('Next')),
                            ),
                          ],
                        ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
