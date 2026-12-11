import 'package:flutter/material.dart';

import '../models.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';
import 'search_page.dart';
import 'thread_page.dart';

/// 探索页：关注 / 热门 / 推荐三列（对照 TiebaLite ExplorePage 的 Concern / Hot / Personalized）。
class ExplorePage extends StatefulWidget {
  const ExplorePage({super.key});

  @override
  State<ExplorePage> createState() => _ExplorePageState();
}

class _ExplorePageState extends State<ExplorePage> with SingleTickerProviderStateMixin {
  late final TabController _tabController = TabController(length: 3, vsync: this);

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  List<TiebaThread> _threadsForTab(FeibaState state, int index) {
    if (index == 0) {
      final followedIds = state.followedForums.map((forum) => forum.id).toSet();
      return state.threads.where((thread) => followedIds.contains(thread.forumId)).toList();
    }
    if (index == 1) {
      final sorted = <TiebaThread>[...state.threads];
      sorted.sort((a, b) => b.likeCount.compareTo(a.likeCount));
      return sorted;
    }
    return state.threads;
  }

  Widget _list(BuildContext context, FeibaState state, List<TiebaThread> threads) {
    if (threads.isEmpty) {
      return const EmptyState(icon: Icons.explore_outlined, message: '暂无内容，连接账号后将加载真实推荐流');
    }
    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 16),
      itemCount: threads.length,
      itemBuilder: (context, index) {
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
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = FeibaScope.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('探索'),
        actions: <Widget>[
          IconButton(
            tooltip: '搜索',
            onPressed: () {
              Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const SearchPage()));
            },
            icon: const Icon(Icons.search),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          tabs: const <Widget>[Tab(text: '关注'), Tab(text: '热门'), Tab(text: '推荐')],
        ),
      ),
      body: Column(
        children: <Widget>[
          if (state.loadingRemote) const LinearProgressIndicator(),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: <Widget>[_list(context, state, _threadsForTab(state, 0)), _list(context, state, _threadsForTab(state, 1)), _list(context, state, _threadsForTab(state, 2))],
            ),
          ),
        ],
      ),
    );
  }
}
