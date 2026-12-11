import 'dart:async';

import 'package:flutter/material.dart';

import '../models.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';
import 'forums_page.dart';
import 'profile_page.dart';
import 'thread_page.dart';

/// 搜索页：吧/主题帖/用户三个页签（对照 TiebaLite SearchPage 的 SearchTabRow），
/// 空查询时展示搜索历史与热门的吧。
class SearchPage extends StatefulWidget {
  const SearchPage({super.key});

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> with SingleTickerProviderStateMixin {
  final TextEditingController _controller = TextEditingController();
  late final TabController _tabController = TabController(length: 3, vsync: this);
  String _query = '';
  List<Forum> _remoteForums = <Forum>[];
  List<TiebaUser> _remoteUsers = <TiebaUser>[];
  List<TiebaThread> _remoteThreads = <TiebaThread>[];
  bool _hasRemoteResults = false;
  bool _searchingRemote = false;
  Timer? _debounceTimer;
  int _threadSortType = 5;

  @override
  void dispose() {
    _controller.dispose();
    _debounceTimer?.cancel();
    _tabController.dispose();
    super.dispose();
  }

  void _applyQuery(String value) {
    setState(() {
      _query = value;
      _controller.text = value;
      _controller.selection = TextSelection.collapsed(offset: value.length);
    });
    unawaited(_runRemoteSearch(value));
  }

  Future<void> _showThreadSortPicker() async {
    final selected = await showDialog<int>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('排序方式'),
        children: <Widget>[
          for (final entry in const <({int value, String label})>[(value: 5, label: '最新发表'), (value: 0, label: '最早发表'), (value: 2, label: '相关性最高')])
            SimpleDialogOption(
              onPressed: () => Navigator.of(context).pop(entry.value),
              child: Row(
                children: <Widget>[
                  Expanded(child: Text(entry.label)),
                  if (_threadSortType == entry.value) const Icon(Icons.check, size: 18),
                ],
              ),
            ),
        ],
      ),
    );
    if (selected == null || selected == _threadSortType || !mounted) return;
    setState(() => _threadSortType = selected);
    unawaited(_runRemoteSearch(_query));
  }

  Future<void> _runRemoteSearch(String value) async {
    final keyword = value.trim();
    if (keyword.isEmpty) {
      if (mounted) {
        setState(() {
          _hasRemoteResults = false;
          _remoteForums = <Forum>[];
          _remoteUsers = <TiebaUser>[];
          _remoteThreads = <TiebaThread>[];
        });
      }
      return;
    }
    if (_searchingRemote || keyword.length < 2) return;
    final state = FeibaScope.of(context);
    if (!state.remoteMode) return;
    setState(() => _searchingRemote = true);
    final result = await state.searchRemote(keyword, threadSort: _threadSortType);
    if (!mounted) return;
    setState(() {
      _searchingRemote = false;
      _hasRemoteResults = true;
      _remoteForums = result.forums;
      _remoteUsers = result.users;
      _remoteThreads = result.threads;
    });
  }

  Widget _historyView(BuildContext context, FeibaState state) {
    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: <Widget>[
        const SectionTitle('搜索历史'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: state.searchHistory.map((item) => ActionChip(label: Text(item), onPressed: () => _applyQuery(item))).toList(),
          ),
        ),
        const SectionTitle('热门的吧'),
        ...state.forums.take(3).map((forum) => ForumListTile(
          forum: forum,
          onTap: () {
            Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => ForumDetailPage(forumId: forum.id)));
          },
          onFollowTap: () => state.toggleFollowForum(forum.id),
        )),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = FeibaScope.of(context);
    final hasQuery = _query.trim().isNotEmpty;
    final forumResults = _hasRemoteResults ? _remoteForums : state.searchForums(_query);
    final threadResults = _hasRemoteResults ? _remoteThreads : state.searchThreads(_query);
    final userResults = _hasRemoteResults ? _remoteUsers : state.searchUsers(_query);
    final allEmpty = forumResults.isEmpty && threadResults.isEmpty && userResults.isEmpty;
    Widget sectionHeader(String label, {required bool invert}) {
      final theme = Theme.of(context);
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(color: invert ? theme.colorScheme.primary : theme.colorScheme.surfaceContainerHighest, borderRadius: BorderRadius.circular(100)),
          child: Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: invert ? theme.colorScheme.onPrimary : theme.colorScheme.onSurfaceVariant)),
        ),
      );
    }

    Widget forumTab() {
      if (!hasQuery) return _historyView(context, state);
      if (_searchingRemote && allEmpty) return const Center(child: CircularProgressIndicator());
      if (forumResults.isEmpty) return const EmptyState(icon: Icons.search_off, message: '没找到相关的吧');
      final keyword = _query.trim().toLowerCase();
      final exactIndex = forumResults.indexWhere((forum) => forum.name.toLowerCase() == keyword);
      final exact = exactIndex >= 0 ? forumResults[exactIndex] : null;
      final fuzzy = exact == null ? forumResults : <Forum>[for (var i = 0; i < forumResults.length; i++) if (i != exactIndex) forumResults[i]];
      Widget tile(Forum forum) => ForumListTile(
        forum: forum,
        onTap: () {
          Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => ForumDetailPage(forumId: forum.id)));
        },
        onFollowTap: () => state.toggleFollowForum(forum.id),
      );
      return ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: <Widget>[
          if (exact != null) ...<Widget>[sectionHeader('精确匹配', invert: true), tile(exact)],
          if (fuzzy.isNotEmpty) ...<Widget>[sectionHeader('模糊匹配', invert: false), ...fuzzy.map(tile)],
        ],
      );
    }

    Widget threadTab() {
      if (!hasQuery) return _historyView(context, state);
      if (_searchingRemote && allEmpty) return const Center(child: CircularProgressIndicator());
      if (threadResults.isEmpty) return const EmptyState(icon: Icons.search_off, message: '没找到相关主题帖');
      return ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: threadResults.map((thread) => ThreadCard(
          thread: thread,
          forum: state.forumById(thread.forumId),
          author: state.userById(thread.authorId),
          onTap: () {
            Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => ThreadPage(threadId: thread.id)));
          },
          onLike: () => state.toggleLikeThread(thread.id),
          onFavorite: () => state.toggleFavoriteThread(thread.id),
        )).toList(),
      );
    }

    Widget userTab() {
      if (!hasQuery) return _historyView(context, state);
      if (_searchingRemote && allEmpty) return const Center(child: CircularProgressIndicator());
      if (userResults.isEmpty) return const EmptyState(icon: Icons.search_off, message: '没找到相关用户');
      final keyword = _query.trim().toLowerCase();
      final exactIndex = userResults.indexWhere((user) => user.name.toLowerCase() == keyword);
      final exact = exactIndex >= 0 ? userResults[exactIndex] : null;
      final fuzzy = exact == null ? userResults : <TiebaUser>[for (var i = 0; i < userResults.length; i++) if (i != exactIndex) userResults[i]];
      Widget tile(TiebaUser user) => ListTile(
        leading: UserAvatar(user: user),
        title: Text(user.name),
        subtitle: Text(user.signature, maxLines: 1, overflow: TextOverflow.ellipsis),
        trailing: LevelBadge(level: user.level),
        onTap: () {
          Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => UserProfilePage(userId: user.id)));
        },
      );
      return ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: <Widget>[
          if (exact != null) ...<Widget>[sectionHeader('精确匹配', invert: true), tile(exact)],
          if (fuzzy.isNotEmpty) ...<Widget>[sectionHeader('模糊匹配', invert: false), ...fuzzy.map(tile)],
        ],
      );
    }

    return PopScope(
      canPop: _query.trim().isEmpty,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _applyQuery('');
      },
      child: Scaffold(
        appBar: AppBar(
        title: TextField(
          controller: _controller,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: '搜索吧、主题帖和用户',
            prefixIcon: Icon(Icons.search),
            border: OutlineInputBorder(),
            isDense: true,
          ),
          onChanged: (value) {
            setState(() => _query = value);
            _debounceTimer?.cancel();
            _debounceTimer = Timer(const Duration(milliseconds: 500), () => unawaited(_runRemoteSearch(value)));
          },
          onSubmitted: (value) {
            state.addSearchHistory(value);
            unawaited(_runRemoteSearch(value));
          },
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(kToolbarHeight),
          child: Center(
            child: SizedBox(
              width: 76 * 3,
              child: TabBar(
                controller: _tabController,
                labelStyle: const TextStyle(fontSize: 13),
                unselectedLabelStyle: const TextStyle(fontSize: 13),
                onTap: (index) {
                  if (index == 1 && _tabController.previousIndex == 1) _showThreadSortPicker();
                },
                tabs: const <Widget>[Tab(text: '吧'), Tab(text: '主题帖'), Tab(text: '用户')],
              ),
            ),
          ),
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: <Widget>[forumTab(), threadTab(), userTab()],
      ),
      ),
    );
  }
}
