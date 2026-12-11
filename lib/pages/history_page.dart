import 'package:flutter/material.dart';

import '../state/app_state.dart';
import '../widgets/common.dart';
import 'thread_page.dart';

/// 历史记录：本次运行内打开过的主题（对照 TiebaLite HistoryListPage）。
class HistoryPage extends StatelessWidget {
  const HistoryPage({super.key});

  @override
  Widget build(BuildContext context) {
    final state = FeibaScope.of(context);
    final threads = state.historyThreads;
    return Scaffold(
      appBar: AppBar(
        title: const Text('历史记录'),
        actions: <Widget>[
          if (threads.isNotEmpty)
            IconButton(tooltip: '清空历史', onPressed: state.clearHistory, icon: const Icon(Icons.delete_outline)),
        ],
      ),
      body: threads.isEmpty
          ? const EmptyState(icon: Icons.history, message: '还没有浏览记录')
          : ListView.builder(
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
            ),
    );
  }
}
