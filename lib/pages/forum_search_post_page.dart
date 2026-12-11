import 'package:flutter/material.dart';

import '../models.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';
import 'thread_page.dart';

/// 吧内搜帖页：关键词输入、搜索历史与本吧帖子筛选（对照 TiebaLite ForumSearchPostPage）。
class ForumSearchPostPage extends StatefulWidget {
  const ForumSearchPostPage({super.key, required this.forumId, required this.forumName});

  final String forumId;
  final String forumName;

  @override
  State<ForumSearchPostPage> createState() => _ForumSearchPostPageState();
}

class _ForumSearchPostPageState extends State<ForumSearchPostPage> {
  final TextEditingController _controller = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _search(FeibaState state, String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return;
    state.addSearchHistory(trimmed);
    setState(() => _query = trimmed);
  }

  @override
  Widget build(BuildContext context) {
    final state = FeibaScope.of(context);
    final theme = Theme.of(context);
    final results = _query.isEmpty ? <TiebaThread>[] : state.threadsOfForum(widget.forumId).where((thread) => thread.title.contains(_query) || thread.content.contains(_query)).toList();
    return Scaffold(
      appBar: AppBar(
        title: TextField(
          controller: _controller,
          autofocus: true,
          decoration: InputDecoration(hintText: '搜索${widget.forumName}的帖子', border: InputBorder.none),
          onSubmitted: (value) => _search(state, value),
        ),
        actions: <Widget>[
          IconButton(tooltip: '搜索', icon: const Icon(Icons.search), onPressed: () => _search(state, _controller.text)),
        ],
      ),
      body: _query.isEmpty ? _history(context, state, theme) : _results(context, state, results),
    );
  }

  Widget _history(BuildContext context, FeibaState state, ThemeData theme) {
    if (state.searchHistory.isEmpty) {
      return const EmptyState(icon: Icons.search_outlined, message: '暂无搜索历史');
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      children: <Widget>[
        Row(
          children: <Widget>[
            Text('搜索历史', style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
            const Spacer(),
            TextButton(onPressed: state.clearSearchHistory, child: const Text('清空全部')),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: state.searchHistory.map((item) => ActionChip(label: Text(item), onPressed: () { _controller.text = item; _search(state, item); })).toList(),
        ),
      ],
    );
  }

  Widget _results(BuildContext context, FeibaState state, List<TiebaThread> results) {
    if (results.isEmpty) {
      return const EmptyState(icon: Icons.search_off_outlined, message: '暂无搜索结果');
    }
    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 16),
      itemCount: results.length,
      itemBuilder: (context, index) {
        final thread = results[index];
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
}
