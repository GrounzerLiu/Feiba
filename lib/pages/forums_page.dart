import 'package:flutter/material.dart';

import '../models.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';
import '../widgets/network_image.dart';
import 'forum_rule_page.dart';
import 'forum_search_post_page.dart';
import 'new_thread_page.dart';
import 'thread_page.dart';

/// 吧列表：全部社区与关注开关。
class ForumsPage extends StatelessWidget {
  const ForumsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final state = FeibaScope.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('全部的吧')),
      body: state.forums.isEmpty
          ? const EmptyState(icon: Icons.forum_outlined, message: '暂无吧，登录后将显示你关注的吧')
          : ListView.separated(
              padding: const EdgeInsets.symmetric(vertical: 8),
              itemCount: state.forums.length,
        separatorBuilder: (_, _) => const Divider(height: 1, indent: 72),
        itemBuilder: (context, index) {
          final forum = state.forums[index];
          return ForumListTile(
            forum: forum,
            onTap: () {
              Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => ForumDetailPage(forumId: forum.id)));
            },
            onFollowTap: () => state.toggleFollowForum(forum.id),
          );
        },
      ),
    );
  }
}

class ForumListTile extends StatelessWidget {
  const ForumListTile({super.key, required this.forum, required this.onTap, required this.onFollowTap});

  final Forum forum;
  final VoidCallback onTap;
  final VoidCallback onFollowTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListTile(
      onTap: onTap,
      leading: ClipOval(
        child: SizedBox(
          width: 40,
          height: 40,
          child: forum.avatarUrl == null || forum.avatarUrl!.isEmpty
              ? CircleAvatar(backgroundColor: Color(forum.colorSeed), child: Text(forum.name.substring(0, 1), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)))
              : FeibaNetworkImage(url: forum.avatarUrl!, width: 40, height: 40, fallback: CircleAvatar(backgroundColor: Color(forum.colorSeed), child: Text(forum.name.substring(0, 1), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)))),
        ),
      ),
      title: Text(forum.name),
      subtitle: Text(
        '${forum.description}\n关注 ${formatCount(forum.memberCount)} · 主题 ${formatCount(forum.threadCount)}',
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
      ),
      trailing: IconButton(
        tooltip: forum.isFollowing ? '已关注，点击取消' : '关注这个吧',
        onPressed: onFollowTap,
        icon: Icon(forum.isFollowing ? Icons.favorite : Icons.favorite_border),
        color: forum.isFollowing ? theme.colorScheme.primary : null,
      ),
    );
  }
}

/// 单个吧的页面：吧资料、关注按钮、发帖入口与主题列表（远程模式下走 frs 真实列表）。
class ForumDetailPage extends StatefulWidget {
  const ForumDetailPage({super.key, required this.forumId});

  final String forumId;

  @override
  State<ForumDetailPage> createState() => _ForumDetailPageState();
}

class _ForumDetailPageState extends State<ForumDetailPage> with SingleTickerProviderStateMixin {
  late final TabController _tabController = TabController(length: 2, vsync: this);
  final ScrollController _latestScroll = ScrollController();
  final ScrollController _goodScroll = ScrollController();

  @override
  void dispose() {
    _tabController.dispose();
    _latestScroll.dispose();
    _goodScroll.dispose();
    super.dispose();
  }
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        final scope = FeibaScope.of(context);
        scope.recordForumHistory(widget.forumId);
        scope.refreshForumThreads(widget.forumId);
        scope.refreshForumGoodThreads(widget.forumId);
      }
    });
  }

  Widget? _buildFab(BuildContext context, FeibaState state, String forumId) {
    final function = state.forumFabFunction;
    if (function == 'hide') return null;
    if (function == 'refresh') {
      return FloatingActionButton(
        tooltip: '刷新',
        onPressed: () {
          if (_tabController.index == 1) {
            state.refreshForumGoodThreads(forumId);
          } else {
            state.refreshForumThreads(forumId);
          }
        },
        child: const Icon(Icons.refresh),
      );
    }
    if (function == 'back_to_top') {
      return FloatingActionButton(
        tooltip: '回到顶部',
        onPressed: () {
          final controller = _tabController.index == 1 ? _goodScroll : _latestScroll;
          controller.animateTo(0, duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
        },
        child: const Icon(Icons.vertical_align_top),
      );
    }
    return FloatingActionButton(
      tooltip: '发帖',
      onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => NewThreadPage(forumId: forumId))),
      child: const Icon(Icons.edit_outlined),
    );
  }

  Widget _threadList(BuildContext context, FeibaState state, List<TiebaThread> threads, ScrollController controller, VoidCallback onLoadMore) {
    if (threads.isEmpty) {
      return const EmptyState(icon: Icons.article_outlined, message: '这个吧还没有主题，来发表第一帖吧');
    }
    return RefreshIndicator(
      onRefresh: () async => onLoadMore(),
      child: ListView.builder(
        controller: controller,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 24),
        itemCount: threads.length + (state.remoteMode ? 1 : 0),
        itemBuilder: (context, index) {
          if (index == threads.length) {
            return Center(child: TextButton(onPressed: onLoadMore, child: const Text('加载更多主题')));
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
    final forumId = widget.forumId;
    final state = FeibaScope.of(context);
    final forum = state.forumById(forumId);
    final threads = state.threadsOfForum(forumId);
    final sortType = state.forumSortType(forumId);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(forum.name),
        actions: <Widget>[
          IconButton(
            tooltip: '搜索本吧帖子',
            icon: const Icon(Icons.search),
            onPressed: () {
              Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => ForumSearchPostPage(forumId: forumId, forumName: forum.name)));
            },
          ),
          PopupMenuButton<int>(
            tooltip: '排序方式',
            icon: const Icon(Icons.sort),
            onSelected: (value) => state.refreshForumThreads(forumId, sortType: value),
            itemBuilder: (context) => <PopupMenuEntry<int>>[
              PopupMenuItem<int>(value: 0, child: Row(children: <Widget>[const Text('回复时间'), if (sortType == 0) const Icon(Icons.check, size: 18)])),
              PopupMenuItem<int>(value: 1, child: Row(children: <Widget>[const Text('发表时间'), if (sortType == 1) const Icon(Icons.check, size: 18)])),
            ],
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          tabs: const <Widget>[Tab(text: '最新'), Tab(text: '精华')],
        ),
      ),
      floatingActionButton: _buildFab(context, state, forumId),
      body: Column(
        children: <Widget>[
          Card(
            margin: const EdgeInsets.fromLTRB(12, 12, 12, 6),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      ClipOval(
                        child: SizedBox(
                          width: 52,
                          height: 52,
                          child: forum.avatarUrl == null || forum.avatarUrl!.isEmpty
                              ? CircleAvatar(radius: 26, backgroundColor: Color(forum.colorSeed), child: Text(forum.name.substring(0, 1), style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w600)))
                              : FeibaNetworkImage(url: forum.avatarUrl!, width: 52, height: 52, fallback: CircleAvatar(radius: 26, backgroundColor: Color(forum.colorSeed), child: Text(forum.name.substring(0, 1), style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w600)))),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(forum.name, style: theme.textTheme.titleLarge),
                            Text(forum.description, style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: <Widget>[
                      Text('关注 ${formatCount(forum.memberCount)}', style: theme.textTheme.bodyMedium),
                      const SizedBox(width: 16),
                      Text('主题 ${formatCount(forum.threadCount)}', style: theme.textTheme.bodyMedium),
                      const Spacer(),
                      OutlinedButton(
                        onPressed: () => state.signOneForum(forum.id),
                        child: const Text('签到'),
                      ),
                      const SizedBox(width: 8),
                      FilledButton.tonalIcon(
                        onPressed: () => state.toggleFollowForum(forum.id),
                        icon: Icon(forum.isFollowing ? Icons.check : Icons.add),
                        label: Text(forum.isFollowing ? '已关注' : '关注'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.gavel_outlined),
            title: const Text('吧规'),
            subtitle: const Text('查看本吧规则'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => ForumRulePage(forum: forum))),
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: <Widget>[
                _threadList(context, state, threads, _latestScroll, () => state.refreshForumThreads(forumId)),
                _threadList(context, state, state.goodThreadsOfForum(forumId), _goodScroll, () => state.refreshForumGoodThreads(forumId, loadMore: true)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
