import 'package:flutter/material.dart';

import '../state/app_state.dart';
import '../widgets/common.dart';
import 'forums_page.dart';
import 'profile_page.dart';
import 'thread_page.dart';

/// 搜索页：按吧、主题帖、用户三个维度聚合结果，空查询时展示历史与热门吧。
class SearchPage extends StatefulWidget {
  const SearchPage({super.key});

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final TextEditingController _controller = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _applyQuery(String value) {
    setState(() {
      _query = value;
      _controller.text = value;
      _controller.selection = TextSelection.collapsed(offset: value.length);
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = FeibaScope.of(context);
    final hasQuery = _query.trim().isNotEmpty;
    final forumResults = state.searchForums(_query);
    final threadResults = state.searchThreads(_query);
    final userResults = state.searchUsers(_query);
    return Scaffold(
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
          onChanged: (value) => setState(() => _query = value),
          onSubmitted: (value) => state.addSearchHistory(value),
        ),
      ),
      body: !hasQuery
          ? ListView(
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
            )
          : forumResults.isEmpty && threadResults.isEmpty && userResults.isEmpty
              ? const EmptyState(icon: Icons.search_off, message: '没找到相关内容，换个关键词试试')
              : ListView(
                  padding: const EdgeInsets.only(bottom: 24),
                  children: <Widget>[
                    if (forumResults.isNotEmpty) ...<Widget>[
                      const SectionTitle('吧'),
                      ...forumResults.map((forum) => ForumListTile(
                        forum: forum,
                        onTap: () {
                          Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => ForumDetailPage(forumId: forum.id)));
                        },
                        onFollowTap: () => state.toggleFollowForum(forum.id),
                      )),
                    ],
                    if (userResults.isNotEmpty) ...<Widget>[
                      const SectionTitle('用户'),
                      ...userResults.map((user) => ListTile(
                        leading: UserAvatar(user: user),
                        title: Text(user.name),
                        subtitle: Text(user.signature, maxLines: 1, overflow: TextOverflow.ellipsis),
                        trailing: LevelBadge(level: user.level),
                        onTap: () {
                          Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => UserProfilePage(userId: user.id)));
                        },
                      )),
                    ],
                    if (threadResults.isNotEmpty) ...<Widget>[
                      const SectionTitle('主题帖'),
                      ...threadResults.map((thread) => ThreadCard(
                        thread: thread,
                        forum: state.forumById(thread.forumId),
                        author: state.userById(thread.authorId),
                        onTap: () {
                          Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => ThreadPage(threadId: thread.id)));
                        },
                        onLike: () => state.toggleLikeThread(thread.id),
                        onFavorite: () => state.toggleFavoriteThread(thread.id),
                      )),
                    ],
                  ],
                ),
    );
  }
}
