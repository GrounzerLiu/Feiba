import 'package:flutter/material.dart';

import '../state/app_state.dart';
import '../widgets/common.dart';
import 'forums_page.dart';
import 'search_page.dart';
import 'account_login.dart';
import 'thread_page.dart';

/// 首页：关注的吧 + 推荐帖子流（下拉可刷新）。
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final state = FeibaScope.of(context);
    final theme = Theme.of(context);
    final followed = state.followedForums;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Feiba', style: TextStyle(fontWeight: FontWeight.w800)),
        actions: <Widget>[
          IconButton(
            tooltip: '搜索',
            onPressed: () {
              Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const SearchPage()));
            },
            icon: const Icon(Icons.search),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          if (state.remoteMode) {
            await state.refreshRemoteFeed();
          } else {
            await Future<void>.delayed(const Duration(milliseconds: 600));
            state.reload();
          }
        },
        child: ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: <Widget>[
            if (state.loadingRemote) const LinearProgressIndicator(),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
              child: Text('关注的吧', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
            ),
            if (followed.isEmpty)
              const Padding(padding: EdgeInsets.symmetric(horizontal: 16), child: Text('还没关注任何吧，去「探索」页面逛逛再关注几个'))
            else
              SizedBox(
                height: 42,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  itemCount: followed.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final forum = followed[index];
                    return ActionChip(
                      avatar: CircleAvatar(radius: 9, backgroundColor: Color(forum.colorSeed), child: Text(forum.name.substring(0, 1), style: const TextStyle(fontSize: 11, color: Colors.white))),
                      label: Text(forum.name),
                      onPressed: () {
                        Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => ForumDetailPage(forumId: forum.id)));
                      },
                    );
                  },
                ),
              ),
            const SectionTitle('为你推荐'),
            if (state.threads.isEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text('暂无内容，登录后将加载你的推荐流。', style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: () => showAccountLoginOptions(context, state),
                      icon: const Icon(Icons.login),
                      label: const Text('去登录'),
                    ),
                  ],
                ),
              ),
            ...state.threads.map((thread) => ThreadCard(
              thread: thread,
              forum: state.forumById(thread.forumId),
              author: state.userById(thread.authorId),
              onTap: () {
                Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => ThreadPage(threadId: thread.id)));
              },
              onLike: () => state.toggleLikeThread(thread.id),
              onFavorite: () => state.toggleFavoriteThread(thread.id),
            )),
          if (state.remoteMode && state.threads.isNotEmpty)
            Center(child: TextButton(onPressed: () => state.loadMorePersonalized(), child: const Text('加载更多推荐'))),
          ],
        ),
      ),
    );
  }
}
