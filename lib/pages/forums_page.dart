import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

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
  double _headerOffset = 0;
  static const double _headerHeight = 300;

  bool get _headerCollapsed => _headerOffset >= _headerHeight - 1;

  void _onScroll() {
    if (!mounted) return;
    final controller = _tabController.index == 0 ? _latestScroll : _goodScroll;
    final offset = controller.hasClients ? controller.position.pixels.clamp(0.0, _headerHeight) : 0.0;
    if (offset != _headerOffset) setState(() => _headerOffset = offset.toDouble());
  }

  @override
  void dispose() {
    _tabController.removeListener(_onScroll);
    _latestScroll.removeListener(_onScroll);
    _goodScroll.removeListener(_onScroll);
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
        scope.refreshGoodClassifies(widget.forumId);
        _latestScroll.addListener(_onScroll);
        _goodScroll.addListener(_onScroll);
        _tabController.addListener(_onScroll);
        _tabController.addListener(() {
          if (mounted) setState(() {});
        });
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

  Widget _forumTabRow(FeibaState state, String forumId, int sortType) {
    final theme = Theme.of(context);
    final selected = _tabController.index;
    Widget tab(int index, String label, VoidCallback onTap) {
      final isSelected = selected == index;
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          height: 48,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          alignment: Alignment.center,
          decoration: BoxDecoration(border: Border(bottom: BorderSide(color: isSelected ? theme.colorScheme.primary : Colors.transparent, width: 2))),
          child: Text(label, style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: isSelected ? theme.colorScheme.primary : theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.6))),
        ),
      );
    }

    return Row(
      children: <Widget>[
        tab(0, '最新', () {
          if (selected == 0) {
            _showForumSortPicker(state, forumId, sortType);
          } else {
            _tabController.animateTo(0);
          }
        }),
        tab(1, '精华', () {
          if (selected != 1) _tabController.animateTo(1);
        }),
      ],
    );
  }

  Future<void> _showForumSortPicker(FeibaState state, String forumId, int sortType) async {
    final selected = await showDialog<int>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('排序方式'),
        children: <Widget>[
          for (final entry in const <({int value, String label})>[(value: 0, label: '回复时间排序'), (value: 1, label: '发表时间排序')])
            SimpleDialogOption(
              onPressed: () => Navigator.of(context).pop(entry.value),
              child: Row(
                children: <Widget>[
                  Expanded(child: Text(entry.label)),
                  if (sortType == entry.value) const Icon(Icons.check, size: 18),
                ],
              ),
            ),
        ],
      ),
    );
    if (selected == null || selected == sortType || !mounted) return;
    state.refreshForumThreads(forumId, sortType: selected);
  }

  Widget _goodClassifyRow(FeibaState state, String forumId) {
    final theme = Theme.of(context);
    final selectedId = state.selectedGoodClassifyOf(forumId);
    final classifies = state.goodClassifiesOf(forumId);
    return SizedBox(
      height: 36,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        itemCount: classifies.length,
        separatorBuilder: (context, index) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final classify = classifies[index];
          final selected = selectedId == classify.id;
          return GestureDetector(
            onTap: () => state.selectGoodClassify(forumId, classify.id),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              decoration: BoxDecoration(color: selected ? theme.colorScheme.primary : theme.colorScheme.surfaceContainerHighest, borderRadius: BorderRadius.circular(100)),
              alignment: Alignment.center,
              child: Text(classify.name, style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: selected ? theme.colorScheme.onPrimary : theme.colorScheme.onSurface)),
            ),
          );
        },
      ),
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
        itemCount: threads.length + 1 + (state.remoteMode ? 1 : 0),
        itemBuilder: (context, index) {
          if (index == 0) {
            final forum = state.forumById(widget.forumId);
            return ListTile(
              leading: const Icon(Icons.gavel_outlined),
              title: const Text('吧规'),
              subtitle: const Text('查看本吧规则'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => ForumRulePage(forum: forum))),
            );
          }
          if (index == threads.length + 1) {
            return Center(child: TextButton(onPressed: onLoadMore, child: const Text('加载更多主题')));
          }
          final thread = threads[index - 1];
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
        title: Text(_headerCollapsed ? (forum.name.endsWith('吧') ? forum.name : '${forum.name}吧') : ''),
        actions: <Widget>[
          IconButton(
            tooltip: '搜索本吧帖子',
            icon: const Icon(Icons.search),
            onPressed: () {
              Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => ForumSearchPostPage(forumId: forumId, forumName: forum.name)));
            },
          ),
          PopupMenuButton<String>(
            tooltip: '更多',
            icon: const Icon(Icons.more_vert),
            onSelected: (value) async {
              await Clipboard.setData(ClipboardData(text: 'https://tieba.baidu.com/f?kw=${Uri.encodeComponent(forum.name)}'));
              if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('链接已复制')));
            },
            itemBuilder: (context) => const <PopupMenuEntry<String>>[
              PopupMenuItem<String>(value: 'share', child: Text('分享吧')),
            ],
          ),
        ],
      ),
      floatingActionButton: _buildFab(context, state, forumId),
      body: Column(
        children: <Widget>[
          SizedBox(
            height: (_headerHeight - _headerOffset).clamp(0.0, _headerHeight),
            child: ClipRect(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                child: SingleChildScrollView(
                  child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                  Row(
                    children: <Widget>[
                      ClipOval(
                        child: SizedBox(
                          width: 40,
                          height: 40,
                          child: forum.avatarUrl == null || forum.avatarUrl!.isEmpty
                              ? CircleAvatar(radius: 20, backgroundColor: Color(forum.colorSeed), child: Text(forum.name.substring(0, 1), style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w600)))
                              : FeibaNetworkImage(url: forum.avatarUrl!, width: 40, height: 40, fallback: CircleAvatar(radius: 20, backgroundColor: Color(forum.colorSeed), child: Text(forum.name.substring(0, 1), style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w600)))),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(forum.name.endsWith('吧') ? forum.name : '${forum.name}吧', style: theme.textTheme.titleLarge),
                            const SizedBox.shrink(),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: 20),
                    decoration: BoxDecoration(color: theme.colorScheme.surfaceContainerHighest, borderRadius: BorderRadius.circular(8)),
                    child: IntrinsicHeight(
                      child: Row(
                        children: <Widget>[
                          Expanded(child: Column(children: <Widget>[Text(formatCount(forum.memberCount), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)), const SizedBox(height: 4), Text('关注人数', style: TextStyle(fontSize: 12, color: theme.colorScheme.onSurfaceVariant))])),
                          const VerticalDivider(width: 1, thickness: 1),
                          Expanded(child: Column(children: <Widget>[Text(formatCount(forum.threadCount), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)), const SizedBox(height: 4), Text('主题数', style: TextStyle(fontSize: 12, color: theme.colorScheme.onSurfaceVariant))])),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                    decoration: BoxDecoration(color: theme.colorScheme.surfaceContainerHighest, borderRadius: BorderRadius.circular(100)),
                    child: Text('吧简介', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: theme.colorScheme.onSurface)),
                  ),
                  const SizedBox(height: 8),
                  Text(forum.description, style: theme.textTheme.bodyMedium),
                  const SizedBox(height: 16),
                  Row(
                    children: <Widget>[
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
            ),
          ),
          _forumTabRow(state, forumId, sortType),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: <Widget>[
                _threadList(context, state, threads, _latestScroll, () => state.refreshForumThreads(forumId)),
                Column(children: <Widget>[if (state.goodClassifiesOf(forumId).isNotEmpty) _goodClassifyRow(state, forumId), Expanded(child: _threadList(context, state, state.goodThreadsOfForum(forumId), _goodScroll, () => state.refreshForumGoodThreads(forumId, loadMore: true)))]),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
