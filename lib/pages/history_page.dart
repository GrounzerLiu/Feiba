import 'package:flutter/material.dart';

import '../state/app_state.dart';
import '../widgets/common.dart';
import 'forums_page.dart';
import 'thread_page.dart';

/// 历史记录：浏览过的主题与吧两页（对照 TiebaLite HistoryPage 的主题/吧页签）。
class HistoryPage extends StatefulWidget {
  const HistoryPage({super.key});

  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> with SingleTickerProviderStateMixin {
  late final TabController _tabController = TabController(length: 2, vsync: this);

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Widget _threadsTab(BuildContext context, FeibaState state) {
    final threads = state.historyThreads;
    if (threads.isEmpty) {
      return const EmptyState(icon: Icons.history, message: '还没有浏览记录');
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

  Widget _forumsTab(BuildContext context, FeibaState state) {
    final forums = state.forums.where((forum) => state.historyForumIds.contains(forum.id)).toList();
    if (forums.isEmpty) {
      return const EmptyState(icon: Icons.forum_outlined, message: '还没有浏览记录');
    }
    return ListView(
      padding: const EdgeInsets.only(bottom: 16),
      children: forums.map((forum) => ForumListTile(
        forum: forum,
        onTap: () {
          Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => ForumDetailPage(forumId: forum.id)));
        },
        onFollowTap: () => state.toggleFollowForum(forum.id),
      )).toList(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = FeibaScope.of(context);
    final hasAny = state.historyThreads.isNotEmpty || state.historyForumIds.isNotEmpty;
    return Scaffold(
      appBar: AppBar(
        title: const Text('历史记录'),
        actions: <Widget>[
          if (hasAny)
            IconButton(
              tooltip: '清空历史',
              onPressed: () {
                state.clearHistory();
                state.clearForumHistory();
              },
              icon: const Icon(Icons.delete_outline),
            ),
        ],
        bottom: TabBar(
          controller: _tabController,
          tabs: const <Widget>[Tab(text: '主题'), Tab(text: '吧')],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: <Widget>[_threadsTab(context, state), _forumsTab(context, state)],
      ),
    );
  }
}
