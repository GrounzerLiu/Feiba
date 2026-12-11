import 'dart:async';

import 'package:flutter/material.dart';
import '../models.dart';

import '../state/app_state.dart';
import '../widgets/common.dart';
import 'account_login.dart';
import 'history_page.dart';
import 'settings_page.dart';
import 'thread_page.dart';
import 'follow_list_page.dart';
import 'about_page.dart';
import 'theme_settings_page.dart';
import 'webview_page.dart';

/// 「我的」页：当前用户资料、统计与常用入口。
class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    final state = FeibaScope.of(context);
    final user = state.currentUser;
    final theme = Theme.of(context);
    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () async {
          if (state.loggedIn) await state.refreshMyProfile();
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.only(bottom: 24),
        children: <Widget>[
          if (!state.loggedIn)
            InkWell(
              onTap: () => showAccountLoginOptions(context, state),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 24, 16, 16),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          const Text('点击登录', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                          const SizedBox(height: 4),
                          Text('登录后可同步你的吧、收藏与通知', style: TextStyle(fontSize: 12, color: theme.colorScheme.onSurfaceVariant)),
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(color: theme.colorScheme.surfaceContainerHighest, shape: BoxShape.circle),
                      child: Icon(Icons.account_circle, color: theme.colorScheme.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
            )
          else
            Card(
              margin: const EdgeInsets.fromLTRB(12, 12, 12, 6),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  InkWell(
                    onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => UserProfilePage(userId: user.id))),
                    child: Row(
                      children: <Widget>[
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(user.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
                              const SizedBox(height: 4),
                              Text(user.signature.isEmpty ? '暂无简介' : user.signature, style: TextStyle(fontSize: 12, color: theme.colorScheme.onSurfaceVariant)),
                            ],
                          ),
                        ),
                        const SizedBox(width: 16),
                        UserAvatar(user: user, radius: 32),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
                    decoration: BoxDecoration(color: theme.colorScheme.surfaceContainerHighest, borderRadius: BorderRadius.circular(8)),
                    child: Row(
                      children: <Widget>[
                        Expanded(
                          child: InkWell(
                            onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const FollowListPage())),
                            child: Column(
                              children: <Widget>[
                                Text(user.followingCount.toString(), style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
                                Text('关注', style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                              ],
                            ),
                          ),
                        ),
                        const VerticalDivider(width: 1, thickness: 1),
                        _StatItem(value: user.fansCount.toString(), label: '粉丝'),
                        const VerticalDivider(width: 1, thickness: 1),
                        _StatItem(value: user.postCount.toString(), label: '回贴'),
                      ],
                    ),
                  ),
                  if (state.syncMessage.isNotEmpty) ...<Widget>[
                    const SizedBox(height: 10),
                    Text(state.syncMessage, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                  ],
                ],
              ),
            ),
          ),
          if (state.loggedIn)
            ListTile(
              leading: const Icon(Icons.favorite_border),
              title: const Text('我的收藏'),
              subtitle: Text('${state.favoriteThreads.length} 篇主题帖'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const FavoritesPage())),
            ),
          ListTile(
            leading: const Icon(Icons.watch_later_outlined),
            title: const Text('历史记录'),
            subtitle: Text('${state.historyThreads.length} 条浏览记录'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const HistoryPage())),
          ),
          ListTile(
            leading: const Icon(Icons.brush_outlined),
            title: const Text('主题'),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text('夜间模式', style: TextStyle(fontSize: 12, color: theme.colorScheme.onSurfaceVariant)),
                const SizedBox(width: 16),
                Switch(
                  value: state.themeMode == ThemeMode.dark || (state.themeMode == ThemeMode.system && MediaQuery.platformBrightnessOf(context) == Brightness.dark),
                  onChanged: (value) => state.setThemeMode(value ? ThemeMode.dark : ThemeMode.light),
                ),
              ],
            ),
            onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const ThemeSettingsPage())),
          ),
          if (state.loggedIn)
            ListTile(
              leading: const Icon(Icons.help_outline),
              title: const Text('服务中心'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => WebViewPage(
                    initialUrl: 'https://tieba.baidu.com/mo/q/hybrid-main-service/uegServiceCenter?cuid=${state.serviceCuid}&cuid_galaxy2=${state.serviceCuidGalaxy2}&cuid_gid=&timestamp=${DateTime.now().millisecondsSinceEpoch}&_client_version=12.52.1.0&nohead=1',
                  ),
                ),
              ),
            ),
          const Padding(padding: EdgeInsets.symmetric(vertical: 8, horizontal: 16), child: Divider(height: 1)),
          ListTile(
            leading: const Icon(Icons.settings_outlined),
            title: const Text('设置'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const SettingsPage())),
          ),
          ListTile(
            leading: const Icon(Icons.info_outline),
            title: const Text('关于'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const AboutPage())),
          ),
          ],
        ),
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  const _StatItem({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: Column(
        children: <Widget>[
          Text(value, style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
          Text(label, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
        ],
      ),
    );
  }
}

/// 用户主页：资料、关注按钮与该用户发表的主题。
class UserProfilePage extends StatefulWidget {
  const UserProfilePage({super.key, required this.userId});

  final String userId;

  @override
  State<UserProfilePage> createState() => _UserProfilePageState();
}

class _UserProfilePageState extends State<UserProfilePage> with SingleTickerProviderStateMixin {
  late final TabController _tabController = TabController(length: 2, vsync: this);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final state = FeibaScope.of(context);
      unawaited(state.loadUserThreads(widget.userId));
      unawaited(state.loadUserPosts(widget.userId));
      unawaited(state.refreshUserProfile(widget.userId));
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Widget _userThreadList(FeibaState state, List<TiebaThread> threads) {
    if (threads.isEmpty) {
      return const EmptyState(icon: Icons.article_outlined, message: '还没有发表主题帖');
    }
    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 24),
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

  Widget _userPostList(FeibaState state, String userId) {
    final posts = state.userPostsOf(userId);
    if (posts.isEmpty) {
      return const EmptyState(icon: Icons.forum_outlined, message: '还没有发表回帖');
    }
    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 24),
      itemCount: posts.length,
      itemBuilder: (context, index) {
        final post = posts[index];
        final forum = state.forumById(post.forumId);
        return ListTile(
          leading: const Icon(Icons.reply_outlined),
          title: Text(post.content, maxLines: 2, overflow: TextOverflow.ellipsis),
          subtitle: Text('${forum.name} · ${relativeTime(post.createdAt)}', style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant)),
          onTap: () {
            Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => ThreadPage(threadId: post.id)));
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = FeibaScope.of(context);
    final user = state.userById(widget.userId);
    final isMe = user.id == state.currentUserId;
    final threads = state.threadsOfUser(user.id);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(user.name),
        actions: <Widget>[
          if (!isMe)
            PopupMenuButton<String>(
              tooltip: '更多',
              onSelected: (value) {
                if (value == 'block') {
                  state.toggleBlockUser(user.id);
                } else if (value == 'white') {
                  state.toggleWhiteUser(user.id);
                }
              },
              itemBuilder: (context) => <PopupMenuEntry<String>>[
                PopupMenuItem<String>(value: 'block', child: Text(state.isBlocked(user.id) ? '解除屏蔽' : '加入黑名单')),
                PopupMenuItem<String>(value: 'white', child: Text(state.isWhite(user.id) ? '移出白名单' : '加入白名单')),
              ],
            ),
        ],
      ),
      body: Column(
        children: <Widget>[
          Card(
            margin: const EdgeInsets.fromLTRB(12, 12, 12, 12),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: <Widget>[
                  UserAvatar(user: user, radius: 30),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            Flexible(child: Text(user.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700))),
                            const SizedBox(width: 8),
                            LevelBadge(level: user.level),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(user.signature, style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                      ],
                    ),
                  ),
                  if (!isMe)
                    FilledButton.tonalIcon(
                      onPressed: () => state.toggleFollowUser(user.id),
                      icon: Icon(user.isFollowing ? Icons.check : Icons.add),
                      label: Text(user.isFollowing ? '已关注' : '关注'),
                    ),
                ],
              ),
            ),
          ),
          Card(
            margin: const EdgeInsets.fromLTRB(12, 0, 12, 6),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: InkWell(
                      onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => FollowListPage(uid: user.id))),
                      child: Column(
                        children: <Widget>[
                          Text(user.followingCount.toString(), style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
                          Text('关注', style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                        ],
                      ),
                    ),
                  ),
                  Expanded(child: _StatItem(value: user.fansCount.toString(), label: '粉丝')),
                  Expanded(child: _StatItem(value: user.postCount.toString(), label: '回贴')),
                ],
              ),
            ),
          ),
          TabBar(
            controller: _tabController,
            tabs: <Widget>[
              Tab(text: '主题 ${formatCount(threads.length)}'),
              Tab(text: '回帖 ${formatCount(user.postCount)}'),
            ],
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: <Widget>[
                _userThreadList(state, state.profileThreadsOf(user.id)),
                _userPostList(state, user.id),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 我的收藏：被收藏的主题帖列表。
class FavoritesPage extends StatelessWidget {
  const FavoritesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final state = FeibaScope.of(context);
    final threads = state.favoriteThreads;
    return Scaffold(
      appBar: AppBar(title: const Text('我的收藏')),
      body: threads.isEmpty
          ? const EmptyState(icon: Icons.bookmark_border, message: '还没有收藏的主题帖，在帖子右上角点收藏就能加进来')
          : ListView(
              padding: const EdgeInsets.only(top: 8, bottom: 24),
              children: threads.map((thread) => ThreadCard(
                thread: thread,
                forum: state.forumById(thread.forumId),
                author: state.userById(thread.authorId),
                onTap: () {
                  Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => ThreadPage(threadId: thread.id)));
                },
                onLike: () => state.toggleLikeThread(thread.id),
                onFavorite: () => state.toggleFavoriteThread(thread.id),
              )).toList(),
            ),
    );
  }
}
