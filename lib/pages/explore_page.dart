import 'package:flutter/material.dart';

import '../models.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';
import 'search_page.dart';
import 'thread_page.dart';

/// 动态页：工具栏标题+搜索，页签随登录态变化（对照 TiebaLite ExplorePage：
/// 未登录只有推荐/热榜，登录后出现关注页签且默认停在推荐页）。
/// 关注子页按已关注吧过滤已加载帖子，热榜按点赞排序；原版两子页的 protobuf 接口未移植。
class ExplorePage extends StatelessWidget {
  const ExplorePage({super.key});

  @override
  Widget build(BuildContext context) {
    final state = FeibaScope.of(context);
    return _ExploreScaffold(key: ValueKey<bool>(state.loggedIn), loggedIn: state.loggedIn);
  }
}

class _ExploreScaffold extends StatefulWidget {
  const _ExploreScaffold({super.key, required this.loggedIn});

  final bool loggedIn;

  @override
  State<_ExploreScaffold> createState() => _ExploreScaffoldState();
}

class _ExploreScaffoldState extends State<_ExploreScaffold> with SingleTickerProviderStateMixin {
  late final List<String> _tabs = widget.loggedIn ? const <String>['concern', 'personalized', 'hot'] : const <String>['personalized', 'hot'];
  late final TabController _tabController = TabController(length: _tabs.length, initialIndex: widget.loggedIn ? 1 : 0, vsync: this);

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  String _tabLabel(String id) {
    if (id == 'concern') return '关注';
    if (id == 'hot') return '热榜';
    return '推荐';
  }

  List<TiebaThread> _threadsForTab(FeibaState state, String tab) {
    if (tab == 'concern') {
      final followedIds = state.followedForums.map((forum) => forum.id).toSet();
      return state.threads.where((thread) => followedIds.contains(thread.forumId)).toList();
    }
    if (tab == 'hot') {
      final sorted = <TiebaThread>[...state.threads];
      sorted.sort((a, b) => b.likeCount.compareTo(a.likeCount));
      return sorted;
    }
    if (state.showFollowedOnly) {
      final followedIds = state.followedForums.map((forum) => forum.id).toList();
      return state.threads.where((thread) => followedIds.contains(thread.forumId)).toList();
    }
    return state.threads;
  }

  Future<void> _refresh(FeibaState state, String tab) async {
    if (tab == 'personalized' && state.remoteMode) {
      await state.refreshRemoteFeed();
      return;
    }
    await Future<void>.delayed(const Duration(milliseconds: 300));
    state.reload();
  }

  Widget _list(BuildContext context, FeibaState state, String tab) {
    final threads = _threadsForTab(state, tab);
    if (threads.isEmpty) {
      return EmptyState(
        icon: Icons.explore_outlined,
        message: tab == 'concern' ? '关注的吧还没有新帖' : '暂无内容，连接账号后将加载真实推荐流',
      );
    }
    final showLoadMore = tab == 'personalized' && state.remoteMode;
    return RefreshIndicator(
      onRefresh: () => _refresh(state, tab),
      child: ListView.builder(
        padding: const EdgeInsets.only(bottom: 16),
        itemCount: threads.length + (showLoadMore ? 1 : 0),
        itemBuilder: (context, index) {
          if (showLoadMore && index == threads.length) {
            return Center(child: TextButton(onPressed: () => state.loadMorePersonalized(), child: const Text('加载更多')));
          }
          final thread = threads[index];
          return ThreadCard(
            thread: thread,
            forum: state.forumById(thread.forumId),
            author: state.userById(thread.authorId),
            onTap: () {
              Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => ThreadPage(threadId: thread.id)));
            },
            onLike: () => state.toggleLikeThread(thread.id),
            onFavorite: () => state.toggleFavoriteThread(thread.id),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = FeibaScope.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('动态'),
        actions: <Widget>[
          IconButton(
            tooltip: '搜索',
            icon: const Icon(Icons.search),
            onPressed: () {
              Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const SearchPage()));
            },
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          tabs: _tabs.map((id) => Tab(text: _tabLabel(id))).toList(),
        ),
      ),
      body: Column(
        children: <Widget>[
          if (state.loadingRemote) const LinearProgressIndicator(),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: _tabs.map((id) => _list(context, state, id)).toList(),
            ),
          ),
        ],
      ),
    );
  }
}
