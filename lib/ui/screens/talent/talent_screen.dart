import 'dart:async';
import 'package:job_finder_app/l10n/app_localizations.dart';

import 'package:flutter/material.dart';

import '../../../core/config/api_config.dart';
import '../../../core/network/api_client.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/talent_model.dart';
import '../../../state/app_scope.dart';
import '../../widgets/profile_avatar.dart';
import '../chats/chats_screen.dart';
import 'talent_detail_screen.dart';

class TalentScreen extends StatefulWidget {
  const TalentScreen({super.key, this.isVisible = true});

  final bool isVisible;

  @override
  State<TalentScreen> createState() => _TalentScreenState();
}

class _TalentScreenState extends State<TalentScreen> {
  final _searchController = TextEditingController();
  Timer? _searchDebounce;
  Timer? _liveRefreshTimer;
  TalentFilterQuery _filter = TalentFilterQuery();
  List<TalentCandidateModel> _candidates = const [];
  bool _loading = true;
  bool _loadingMore = false;
  bool _initialLoadStarted = false;
  String? _error;
  String? _paginationError;
  int _currentPage = 1;
  int _lastPage = 1;
  int _requestSequence = 0;
  final Set<int> _savingIds = {};

  bool get _canBrowse {
    final role = AppScope.of(context).currentUser?.role.trim().toLowerCase();
    return role == 'job_seeker' || role == 'employer' || role == 'admin';
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialLoadStarted && widget.isVisible && _canBrowse) {
      _initialLoadStarted = true;
      _loadCandidates();
    }
    _syncLiveRefresh();
  }

  @override
  void didUpdateWidget(covariant TalentScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isVisible == widget.isVisible) return;
    if (!widget.isVisible) {
      _requestSequence++;
    } else if (_canBrowse) {
      _initialLoadStarted = true;
      _loadCandidates();
    }
    _syncLiveRefresh();
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _liveRefreshTimer?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _syncLiveRefresh() {
    final state = AppScope.of(context);
    if (!widget.isVisible || !_canBrowse || state.isDemoMode) {
      _liveRefreshTimer?.cancel();
      _liveRefreshTimer = null;
      return;
    }
    if (_liveRefreshTimer?.isActive ?? false) return;
    _liveRefreshTimer = Timer.periodic(
      Duration(seconds: 30),
      (_) => _refreshVisibleCandidates(),
    );
  }

  Future<void> _refreshVisibleCandidates() async {
    if (!mounted ||
        !widget.isVisible ||
        _loading ||
        _loadingMore ||
        _savingIds.isNotEmpty) {
      return;
    }
    final request = ++_requestSequence;
    final visiblePages = _currentPage;
    final repository = AppScope.of(context).talentRepository;
    final refreshed = <TalentCandidateModel>[];
    final seenIds = <int>{};
    var lastPage = _lastPage;

    try {
      for (var pageNumber = 1; pageNumber <= visiblePages; pageNumber++) {
        final page = await repository.fetchCandidates(
          _filter.copyWith(page: pageNumber),
        );
        if (!mounted || request != _requestSequence) return;
        lastPage = page.lastPage;
        for (final candidate in page.candidates) {
          if (seenIds.add(candidate.id)) refreshed.add(candidate);
        }
        if (pageNumber >= page.lastPage) break;
      }
      if (!mounted || request != _requestSequence) return;
      setState(() {
        _candidates = refreshed;
        _currentPage = visiblePages < lastPage ? visiblePages : lastPage;
        _lastPage = lastPage;
      });
    } catch (_) {
      // Keep the last successful directory data if a background refresh fails.
    }
  }

  Future<void> _loadCandidates() async {
    if (!_canBrowse) return;
    final request = ++_requestSequence;
    setState(() {
      _loading = true;
      _loadingMore = false;
      _paginationError = null;
      _error = null;
      _filter = _filter.copyWith(page: 1);
    });
    try {
      final page = await AppScope.of(
        context,
      ).talentRepository.fetchCandidates(_filter);
      if (!mounted || request != _requestSequence) return;
      setState(() {
        _candidates = page.candidates;
        _currentPage = page.currentPage;
        _lastPage = page.lastPage;
      });
    } on ApiException catch (error) {
      if (!mounted || request != _requestSequence) return;
      setState(() => _error = error.friendlyMessage);
    } catch (error) {
      if (!mounted || request != _requestSequence) return;
      setState(() => _error = 'Could not load candidates: $error');
    } finally {
      if (mounted && request == _requestSequence) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _loadMoreCandidates() async {
    if (_loading || _loadingMore || _currentPage >= _lastPage) return;
    final request = ++_requestSequence;
    final nextFilter = _filter.copyWith(page: _currentPage + 1);
    setState(() {
      _loadingMore = true;
      _paginationError = null;
    });
    try {
      final page = await AppScope.of(
        context,
      ).talentRepository.fetchCandidates(nextFilter);
      if (!mounted || request != _requestSequence) return;
      setState(() {
        _candidates = [..._candidates, ...page.candidates];
        _currentPage = page.currentPage;
        _lastPage = page.lastPage;
      });
    } on ApiException catch (error) {
      if (!mounted || request != _requestSequence) return;
      setState(() => _paginationError = error.friendlyMessage);
    } catch (error) {
      if (!mounted || request != _requestSequence) return;
      setState(
        () => _paginationError = 'Could not load more candidates: $error',
      );
    } finally {
      if (mounted && request == _requestSequence) {
        setState(() => _loadingMore = false);
      }
    }
  }

  void _onSearchChanged(String value) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(Duration(milliseconds: 350), () {
      if (!mounted) return;
      setState(() => _filter = _filter.copyWith(search: value));
      _loadCandidates();
    });
  }

  Future<void> _pickArea() async {
    final selected = await showModalBottomSheet<String>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: EdgeInsets.symmetric(vertical: 12),
          children: [
            ListTile(
              title: Text(tr('All provinces')),
              trailing: _filter.province == null ? Icon(Icons.check) : null,
              onTap: () => Navigator.pop(sheetContext, ''),
            ),
            for (final province in ApiConfig.cambodiaLocations)
              ListTile(
                title: Text(province),
                trailing: _filter.province == province
                    ? Icon(Icons.check)
                    : null,
                onTap: () => Navigator.pop(sheetContext, province),
              ),
          ],
        ),
      ),
    );
    if (selected == null || !mounted) return;
    setState(() {
      _filter = _filter.copyWith(
        province: selected.isEmpty ? null : selected,
        clearProvince: selected.isEmpty,
      );
    });
    await _loadCandidates();
  }

  Future<void> _openFilters() async {
    final skillController = TextEditingController(text: _filter.skill ?? '');
    final salaryMinController = TextEditingController(
      text: _filter.salaryMin?.toString() ?? '',
    );
    final salaryMaxController = TextEditingController(
      text: _filter.salaryMax?.toString() ?? '',
    );
    final experienceMinController = TextEditingController(
      text: _filter.experienceMin?.toString() ?? '',
    );
    final experienceMaxController = TextEditingController(
      text: _filter.experienceMax?.toString() ?? '',
    );
    final formKey = GlobalKey<FormState>();

    final values = await showModalBottomSheet<Map<String, String>>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          20,
          20,
          MediaQuery.viewInsetsOf(sheetContext).bottom + 20,
        ),
        child: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        tr('Candidate filters'),
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () {
                        skillController.clear();
                        salaryMinController.clear();
                        salaryMaxController.clear();
                        experienceMinController.clear();
                        experienceMaxController.clear();
                      },
                      child: Text(tr('Reset')),
                    ),
                  ],
                ),
                SizedBox(height: 12),
                TextFormField(
                  controller: skillController,
                  decoration: InputDecoration(
                    labelText: tr('Skill or qualification'),
                    prefixIcon: Icon(Icons.psychology_outlined),
                  ),
                ),
                SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: salaryMinController,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: tr('Minimum salary (USD/month)'),
                        ),
                        validator: _validateNumber,
                      ),
                    ),
                    SizedBox(width: 10),
                    Expanded(
                      child: TextFormField(
                        controller: salaryMaxController,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: tr('Maximum salary (USD/month)'),
                        ),
                        validator: _validateNumber,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: experienceMinController,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: tr('Minimum experience (years)'),
                        ),
                        validator: _validateNumber,
                      ),
                    ),
                    SizedBox(width: 10),
                    Expanded(
                      child: TextFormField(
                        controller: experienceMaxController,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: tr('Maximum experience (years)'),
                        ),
                        validator: _validateNumber,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 18),
                FilledButton(
                  onPressed: () {
                    if (!formKey.currentState!.validate()) return;
                    final minSalary = salaryMinController.text.trim();
                    final maxSalary = salaryMaxController.text.trim();
                    final minExp = experienceMinController.text.trim();
                    final maxExp = experienceMaxController.text.trim();
                    if (minSalary.isNotEmpty &&
                        maxSalary.isNotEmpty &&
                        int.parse(maxSalary) < int.parse(minSalary)) {
                      ScaffoldMessenger.of(sheetContext).showSnackBar(
                        SnackBar(
                          content: Text(
                            tr('Maximum salary must be at least the minimum.'),
                          ),
                        ),
                      );
                      return;
                    }
                    if (minExp.isNotEmpty &&
                        maxExp.isNotEmpty &&
                        int.parse(maxExp) < int.parse(minExp)) {
                      ScaffoldMessenger.of(sheetContext).showSnackBar(
                        SnackBar(
                          content: Text(
                            tr(
                              'Maximum experience must be at least the minimum.',
                            ),
                          ),
                        ),
                      );
                      return;
                    }
                    Navigator.pop(sheetContext, {
                      'skill': skillController.text.trim(),
                      'salaryMin': minSalary,
                      'salaryMax': maxSalary,
                      'experienceMin': minExp,
                      'experienceMax': maxExp,
                    });
                  },
                  child: Text(tr('Apply filters')),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    skillController.dispose();
    salaryMinController.dispose();
    salaryMaxController.dispose();
    experienceMinController.dispose();
    experienceMaxController.dispose();
    if (values == null || !mounted) return;

    int? parse(String key) => int.tryParse(values[key] ?? '');
    setState(() {
      _filter = _filter.copyWith(
        skill: values['skill'],
        clearSkill: values['skill']?.isEmpty ?? true,
        salaryMin: parse('salaryMin'),
        clearSalaryMin: values['salaryMin']?.isEmpty ?? true,
        salaryMax: parse('salaryMax'),
        clearSalaryMax: values['salaryMax']?.isEmpty ?? true,
        experienceMin: parse('experienceMin'),
        clearExperienceMin: values['experienceMin']?.isEmpty ?? true,
        experienceMax: parse('experienceMax'),
        clearExperienceMax: values['experienceMax']?.isEmpty ?? true,
      );
    });
    await _loadCandidates();
  }

  static String? _validateNumber(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    if (int.tryParse(value.trim()) == null) return tr('Enter a whole number.');
    if (int.parse(value.trim()) < 0) return tr('Enter zero or more.');
    return null;
  }

  Future<void> _toggleSaved(TalentCandidateModel candidate) async {
    if (_savingIds.contains(candidate.id)) return;
    setState(() => _savingIds.add(candidate.id));
    try {
      final saved = await AppScope.of(context).talentRepository
          .toggleSavedCandidate(
            candidate.id,
            currentlySaved: candidate.isSaved,
          );
      if (!mounted) return;
      setState(() {
        _candidates = _candidates
            .map(
              (item) => item.id == candidate.id
                  ? item.copyWith(isSaved: saved)
                  : item,
            )
            .toList();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            tr(saved ? 'Candidate saved.' : 'Candidate removed from saved.'),
          ),
        ),
      );
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.friendlyMessage)));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(tr('Could not update saved candidates: $error')),
        ),
      );
    } finally {
      if (mounted) setState(() => _savingIds.remove(candidate.id));
    }
  }

  Future<void> _openSavedCandidates() async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute<void>(
        builder: (_) => SavedTalentsScreen(
          canContact:
              AppScope.of(context).currentUser?.role.toLowerCase() ==
              'employer',
        ),
      ),
    );
    if (mounted) await _loadCandidates();
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final role = state.currentUser?.role.trim().toLowerCase();
    final canBrowse =
        role == 'job_seeker' || role == 'employer' || role == 'admin';
    final canSave = role == 'employer' || role == 'admin';
    if (state.isDemoMode) {
      return const _TalentAccessState(
        icon: Icons.cloud_off_outlined,
        title: 'Connect to view registered candidates',
        message:
            'The talent directory shows real job seeker profiles from the connected Laravel API. Sample candidate data is not used here.',
      );
    }
    if (!canBrowse) {
      return const _TalentAccessState(
        icon: Icons.lock_outline_rounded,
        title: 'Sign in to view candidate profiles',
        message: 'Candidate profiles are available to registered accounts.',
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(tr('Talent directory')),
        actions: canSave
            ? [
                IconButton(
                  tooltip: tr('Saved candidates'),
                  onPressed: _openSavedCandidates,
                  icon: Icon(Icons.bookmark_border_rounded),
                ),
              ]
            : null,
      ),
      body: Column(
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(16, 4, 16, 10),
            child: Column(
              children: [
                TextField(
                  controller: _searchController,
                  onChanged: _onSearchChanged,
                  textInputAction: TextInputAction.search,
                  onSubmitted: (value) {
                    _searchDebounce?.cancel();
                    setState(() => _filter = _filter.copyWith(search: value));
                    _loadCandidates();
                  },
                  decoration: InputDecoration(
                    hintText: tr('Search names, skills, experience'),
                    prefixIcon: Icon(Icons.search_rounded),
                    suffixIcon: _searchController.text.isEmpty
                        ? null
                        : IconButton(
                            tooltip: tr('Clear search'),
                            onPressed: () {
                              _searchDebounce?.cancel();
                              _searchController.clear();
                              setState(
                                () => _filter = _filter.copyWith(search: ''),
                              );
                              _loadCandidates();
                            },
                            icon: Icon(Icons.close),
                          ),
                  ),
                ),
                SizedBox(height: 10),
                Row(
                  children: [
                    ChoiceChip(
                      label: Text(tr('Recommended')),
                      selected: _filter.recommended,
                      onSelected: (_) {
                        setState(
                          () => _filter = _filter.copyWith(recommended: true),
                        );
                        _loadCandidates();
                      },
                    ),
                    SizedBox(width: 8),
                    ChoiceChip(
                      label: Text(tr('Recent')),
                      selected: !_filter.recommended,
                      onSelected: (_) {
                        setState(
                          () => _filter = _filter.copyWith(recommended: false),
                        );
                        _loadCandidates();
                      },
                    ),
                    Spacer(),
                    TextButton.icon(
                      onPressed: _pickArea,
                      icon: Icon(Icons.place_outlined, size: 18),
                      label: Text(tr(_filter.province ?? 'Area')),
                    ),
                    IconButton(
                      tooltip: tr('Filter candidates'),
                      onPressed: _openFilters,
                      icon: Icon(Icons.tune_rounded),
                    ),
                  ],
                ),
                if (_filter.hasFilters)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: () {
                        _searchDebounce?.cancel();
                        _searchController.clear();
                        setState(() => _filter = TalentFilterQuery());
                        _loadCandidates();
                      },
                      icon: Icon(Icons.clear_all_rounded, size: 18),
                      label: Text(tr('Clear filters')),
                    ),
                  ),
              ],
            ),
          ),
          if (_loading) LinearProgressIndicator(minHeight: 2),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _loadCandidates,
              child: _error != null
                  ? ListView(
                      padding: EdgeInsets.all(24),
                      children: [
                        SizedBox(height: 90),
                        Icon(Icons.cloud_off_outlined, size: 40),
                        SizedBox(height: 12),
                        Text(tr(_error!), textAlign: TextAlign.center),
                        SizedBox(height: 12),
                        Center(
                          child: OutlinedButton.icon(
                            onPressed: _loadCandidates,
                            icon: Icon(Icons.refresh),
                            label: Text(tr('Try again')),
                          ),
                        ),
                      ],
                    )
                  : _loading && _candidates.isEmpty
                  ? Center(child: CircularProgressIndicator())
                  : _candidates.isEmpty
                  ? ListView(
                      children: [
                        SizedBox(height: 110),
                        Icon(Icons.people_outline_rounded, size: 42),
                        SizedBox(height: 14),
                        Center(
                          child: Text(tr('No candidates match these filters.')),
                        ),
                      ],
                    )
                  : ListView.separated(
                      padding: EdgeInsets.fromLTRB(16, 4, 16, 20),
                      itemCount:
                          _candidates.length +
                          (_currentPage < _lastPage ? 1 : 0),
                      separatorBuilder: (_, _) => SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        if (index == _candidates.length) {
                          return Center(
                            child: _paginationError != null
                                ? Column(
                                    children: [
                                      Text(
                                        _paginationError!,
                                        textAlign: TextAlign.center,
                                      ),
                                      TextButton.icon(
                                        onPressed: _loadMoreCandidates,
                                        icon: Icon(Icons.refresh),
                                        label: Text(tr('Try again')),
                                      ),
                                    ],
                                  )
                                : OutlinedButton.icon(
                                    onPressed: _loadingMore
                                        ? null
                                        : _loadMoreCandidates,
                                    icon: _loadingMore
                                        ? SizedBox.square(
                                            dimension: 16,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                            ),
                                          )
                                        : Icon(Icons.expand_more_rounded),
                                    label: Text(
                                      tr(
                                        _loadingMore
                                            ? 'Loading…'
                                            : 'Load more candidates',
                                      ),
                                    ),
                                  ),
                          );
                        }
                        final candidate = _candidates[index];
                        return _TalentCard(
                          candidate: candidate,
                          canContact: role == 'employer',
                          canSave: canSave,
                          isSaving: _savingIds.contains(candidate.id),
                          onToggleSaved: () => _toggleSaved(candidate),
                        );
                      },
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class SavedTalentsScreen extends StatefulWidget {
  const SavedTalentsScreen({super.key, this.canContact = false});

  final bool canContact;

  @override
  State<SavedTalentsScreen> createState() => _SavedTalentsScreenState();
}

class _SavedTalentsScreenState extends State<SavedTalentsScreen> {
  late Future<TalentCandidatePage> _savedFuture;
  List<TalentCandidateModel> _savedCandidates = const [];
  bool _initialized = false;
  bool _loadingMore = false;
  String? _paginationError;
  int _currentPage = 1;
  int _lastPage = 1;
  final Set<int> _removingIds = {};

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    _savedFuture = AppScope.of(context).talentRepository.fetchSavedCandidates();
  }

  Future<void> _reload() async {
    final next = AppScope.of(context).talentRepository.fetchSavedCandidates();
    setState(() {
      _savedFuture = next;
      _savedCandidates = const [];
      _currentPage = 1;
      _lastPage = 1;
      _paginationError = null;
    });
    try {
      final page = await next;
      if (mounted) {
        setState(() {
          _currentPage = page.currentPage;
          _lastPage = page.lastPage;
        });
      }
    } catch (_) {}
  }

  Future<void> _loadMore(
    List<TalentCandidateModel> firstPage, {
    int? firstCurrentPage,
    int? firstLastPage,
  }) async {
    final currentPage = _savedCandidates.isEmpty
        ? (firstCurrentPage ?? 1)
        : _currentPage;
    final lastPage = _savedCandidates.isEmpty
        ? (firstLastPage ?? 1)
        : _lastPage;
    if (_loadingMore || currentPage >= lastPage) return;
    setState(() {
      _loadingMore = true;
      _paginationError = null;
    });
    try {
      final page = await AppScope.of(
        context,
      ).talentRepository.fetchSavedCandidates(page: currentPage + 1);
      if (!mounted) return;
      setState(() {
        _savedCandidates = [
          ...(_savedCandidates.isEmpty ? firstPage : _savedCandidates),
          ...page.candidates,
        ];
        _currentPage = page.currentPage;
        _lastPage = page.lastPage;
      });
    } on ApiException catch (error) {
      if (mounted) {
        setState(() => _paginationError = error.friendlyMessage);
      }
    } catch (error) {
      if (mounted) {
        setState(
          () =>
              _paginationError = 'Could not load more saved candidates: $error',
        );
      }
    } finally {
      if (mounted) setState(() => _loadingMore = false);
    }
  }

  Future<void> _remove(TalentCandidateModel candidate) async {
    if (_removingIds.contains(candidate.id)) return;
    setState(() => _removingIds.add(candidate.id));
    try {
      await AppScope.of(context).talentRepository.toggleSavedCandidate(
        candidate.id,
        currentlySaved: true,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr('Candidate removed from saved.'))),
      );
      await _reload();
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.friendlyMessage)));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr('Could not remove saved candidate: $error'))),
      );
    } finally {
      if (mounted) setState(() => _removingIds.remove(candidate.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(tr('Saved candidates'))),
      body: RefreshIndicator(
        onRefresh: _reload,
        child: FutureBuilder<TalentCandidatePage>(
          future: _savedFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return ListView(
                padding: EdgeInsets.all(24),
                children: [
                  SizedBox(height: 100),
                  Text(
                    snapshot.error is ApiException
                        ? (snapshot.error as ApiException).friendlyMessage
                        : 'Could not load saved candidates: ${snapshot.error}',
                    textAlign: TextAlign.center,
                  ),
                  Center(
                    child: TextButton.icon(
                      onPressed: _reload,
                      icon: Icon(Icons.refresh),
                      label: Text(tr('Try again')),
                    ),
                  ),
                ],
              );
            }
            final page = snapshot.data;
            final candidates = _savedCandidates.isNotEmpty
                ? _savedCandidates
                : page?.candidates ?? const <TalentCandidateModel>[];
            final hasMore = _savedCandidates.isEmpty
                ? (page?.hasMore ?? false)
                : _currentPage < _lastPage;
            if (candidates.isEmpty) {
              return ListView(
                children: [
                  SizedBox(height: 130),
                  Icon(Icons.bookmark_border_rounded, size: 42),
                  SizedBox(height: 12),
                  Center(child: Text(tr('Saved candidates will appear here.'))),
                ],
              );
            }
            return ListView.separated(
              padding: EdgeInsets.all(16),
              itemCount: candidates.length + (hasMore ? 1 : 0),
              separatorBuilder: (_, _) => SizedBox(height: 12),
              itemBuilder: (context, index) {
                if (index == candidates.length) {
                  return Center(
                    child: _paginationError != null
                        ? Column(
                            children: [
                              Text(
                                _paginationError!,
                                textAlign: TextAlign.center,
                              ),
                              TextButton.icon(
                                onPressed: () => _loadMore(
                                  candidates,
                                  firstCurrentPage: page?.currentPage,
                                  firstLastPage: page?.lastPage,
                                ),
                                icon: Icon(Icons.refresh),
                                label: Text(tr('Try again')),
                              ),
                            ],
                          )
                        : OutlinedButton.icon(
                            onPressed: _loadingMore
                                ? null
                                : () => _loadMore(
                                    candidates,
                                    firstCurrentPage: page?.currentPage,
                                    firstLastPage: page?.lastPage,
                                  ),
                            icon: _loadingMore
                                ? SizedBox.square(
                                    dimension: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : Icon(Icons.expand_more_rounded),
                            label: Text(
                              tr(
                                _loadingMore
                                    ? 'Loading…'
                                    : 'Load more saved candidates',
                              ),
                            ),
                          ),
                  );
                }
                return _TalentCard(
                  candidate: candidates[index],
                  canContact: widget.canContact,
                  canSave: true,
                  isSaving: _removingIds.contains(candidates[index].id),
                  onToggleSaved: () => _remove(candidates[index]),
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class _TalentCard extends StatelessWidget {
  const _TalentCard({
    required this.candidate,
    required this.canContact,
    required this.canSave,
    required this.onToggleSaved,
    this.isSaving = false,
  });

  final TalentCandidateModel candidate;
  final bool canContact;
  final bool canSave;
  final bool isSaving;
  final VoidCallback onToggleSaved;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                ProfileAvatar(
                  name: candidate.name,
                  imageUrl: candidate.avatarUrl,
                  radius: 25,
                  backgroundColor: AppTheme.primary.withValues(alpha: 0.16),
                ),
                SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        candidate.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      SizedBox(height: 3),
                      Text(
                        candidate.headline ?? tr('Job seeker'),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                if (canSave)
                  IconButton(
                    tooltip: tr(
                      candidate.isSaved
                          ? 'Remove saved candidate'
                          : 'Save candidate',
                    ),
                    onPressed: isSaving ? null : onToggleSaved,
                    icon: isSaving
                        ? SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Icon(
                            candidate.isSaved
                                ? Icons.bookmark_rounded
                                : Icons.bookmark_border_rounded,
                            color: candidate.isSaved
                                ? AppTheme.primary
                                : Theme.of(
                                    context,
                                  ).colorScheme.onSurfaceVariant,
                          ),
                  ),
              ],
            ),
            SizedBox(height: 11),
            Wrap(
              spacing: 7,
              runSpacing: 7,
              children: [
                if (candidate.location?.isNotEmpty == true)
                  _TalentPill(Icons.place_outlined, candidate.location!),
                _TalentPill(
                  Icons.work_history_outlined,
                  '${candidate.experienceYears} years experience',
                ),
                if (candidate.expectedSalaryMin != null ||
                    candidate.expectedSalaryMax != null ||
                    candidate.expectedSalary != null)
                  _TalentPill(
                    Icons.payments_outlined,
                    tr(
                      Formatters.salaryRange(
                        min:
                            candidate.expectedSalaryMin ??
                            candidate.expectedSalary,
                        max:
                            candidate.expectedSalaryMax ??
                            candidate.expectedSalary,
                        salaryType:
                            candidate.expectedSalaryMin ==
                                candidate.expectedSalaryMax
                            ? 'fixed'
                            : 'range',
                      ),
                    ),
                  ),
              ],
            ),
            if (candidate.skills.isNotEmpty) ...[
              SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final skill in candidate.skills.take(5))
                    Chip(
                      label: Text(skill),
                      visualDensity: VisualDensity.compact,
                      backgroundColor: Theme.of(
                        context,
                      ).colorScheme.surfaceContainerHighest,
                    ),
                ],
              ),
            ],
            SizedBox(height: 8),
            Row(
              children: [
                Icon(
                  candidate.isActive ? Icons.circle : Icons.schedule_rounded,
                  size: 12,
                  color: candidate.isActive
                      ? AppTheme.accent
                      : Theme.of(context).colorScheme.onSurfaceVariant,
                ),
                SizedBox(width: 6),
                Expanded(
                  child: Text(
                    candidate.recentActivityLabel,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                      fontSize: 12,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () => Navigator.push<void>(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => TalentDetailScreen(
                        candidateId: candidate.id,
                        initialCandidate: candidate,
                      ),
                    ),
                  ),
                  child: Text(tr('Profile')),
                ),
                if (canContact)
                  IconButton(
                    tooltip: tr('Chat with ${candidate.name}'),
                    onPressed: () => ChatsScreen.openConversation(
                      context,
                      candidate.toUserModel(),
                    ),
                    icon: Icon(Icons.chat_bubble_outline_rounded),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _TalentPill extends StatelessWidget {
  const _TalentPill(this.icon, this.label);

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 14,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
          SizedBox(width: 5),
          Text(tr(label), style: TextStyle(fontSize: 11.5)),
        ],
      ),
    );
  }
}

class _TalentAccessState extends StatelessWidget {
  const _TalentAccessState({
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(tr('Talent directory'))),
    body: Center(
      child: Padding(
        padding: EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 44,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
            SizedBox(height: 14),
            Text(
              title,
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 7),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                height: 1.45,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
