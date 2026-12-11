import 'package:flutter/material.dart';

import '../state/app_state.dart';
import '../widgets/common.dart';
import 'account_login.dart';
import 'forums_page.dart';
import 'history_page.dart';
import 'settings_page.dart';
import 'sign_page.dart';
import 'thread_page.dart';
import 'follow_list_page.dart';

/// 「我的」页：当前用户资料、统计与常用入口。
class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    final state = FeibaScope.of(context);
    final user = state.currentUser;
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('我')),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: <Widget>[
          if (!state.loggedIn)
            Card(
              margin: const EdgeInsets.fromLTRB(12, 12, 12, 6),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        CircleAvatar(radius: 26, backgroundColor: theme.colorScheme.surfaceContainerHighest, child: Icon(Icons.person_outline, color: theme.colorScheme.onSurfaceVariant)),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text('未登录', style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
                              const SizedBox(height: 4),
                              Text('登录后可同步你的吧、收藏与通知；未登录时可匿名浏览推荐流与主题详情。', style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: () => showAccountLoginOptions(context, state),
                      icon: const Icon(Icons.login),
                      label: const Text('去登录'),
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
                  Row(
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
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: <Widget>[
                      _StatItem(value: user.followingCount.toString(), label: '关注'),
                      _StatItem(value: user.fansCount.toString(), label: '粉丝'),
                      _StatItem(value: user.postCount.toString(), label: '回贴'),
                    ],
                  ),
                  if (state.syncMessage.isNotEmpty) ...<Widget>[
                    const SizedBox(height: 10),
                    Text(state.syncMessage, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                  ],
                ],
              ),
            ),
          ),
          const SectionTitle('常用入口'),
          Card(
            margin: const EdgeInsets.symmetric(horizontal: 12),
            child: Column(
              children: <Widget>[
                ListTile(
                  leading: const Icon(Icons.bookmark_outline),
                  title: const Text('我的收藏'),
                  subtitle: Text('${state.favoriteThreads.length} 篇主题帖'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const FavoritesPage()));
                  },
                ),
                const Divider(height: 1, indent: 56),
                ListTile(
                  leading: const Icon(Icons.forum_outlined),
                  title: const Text('关注的吧'),
                  subtitle: Text('${state.followedForums.length} 个社区'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const ForumsPage()));
                  },
                ),
                if (state.loggedIn) ...<Widget>[
                  const Divider(height: 1, indent: 56),
                  ListTile(
                    leading: const Icon(Icons.person_outline),
                    title: const Text('我的主页'),
                  subtitle: const Text('查看自己发表的主题'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => UserProfilePage(userId: user.id)));
                  },
                  ),
                ],
                const Divider(height: 1, indent: 56),
                ListTile(
                  leading: const Icon(Icons.history),
                  title: const Text('历史记录'),
                  subtitle: Text('${state.historyThreads.length} 条浏览记录'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const HistoryPage()));
                  },
                ),
                const Divider(height: 1, indent: 56),
                ListTile(
                  leading: const Icon(Icons.event_available_outlined),
                  title: const Text('吧签到'),
                  subtitle: Text(state.loggedIn ? '给已关注的吧签到' : '登录后可签到'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const SignPage()));
                  },
                ),
                const Divider(height: 1, indent: 56),
                ListTile(
                  leading: const Icon(Icons.cloud_outlined),
                  title: const Text('账号连接'),
                  subtitle: Text(state.loggedIn ? '已连接贴吧账号 · 真实接口数据' : '未登录 · 点击去登录'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const SettingsPage()));
                  },
                ),
                const Divider(height: 1, indent: 56),
                ListTile(
                  leading: const Icon(Icons.settings_outlined),
                  title: const Text('设置'),
                  subtitle: const Text('主题、字号与昵称'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const SettingsPage()));
                  },
                ),
              ],
            ),
          ),
          const SectionTitle('关于'),
          Card(
            margin: const EdgeInsets.symmetric(horizontal: 12),
            child: ListTile(
              leading: const Icon(Icons.info_outline),
              title: const Text('关于 Feiba'),
              subtitle: Text(state.loggedIn ? 'Feiba Flutter 版 · 真实接口数据' : 'Feiba Flutter 版 · 未登录'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _showAbout(context),
            ),
          ),
        ],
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

void _showAbout(BuildContext context) {
  showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('关于 Feiba'),
      content: const Text('Feiba 是参考 TiebaLite 产品形态的 Flutter 复刻版（Android 与 Windows 双平台）。当前已接入贴吧部分真实 JSON 接口（签名、推荐流、主题详情、楼中楼、点赞、关注用户、通知）；未填 BDUSS 时使用本地种子数据。发帖、回帖、收藏帖与 protobuf 接口尚未移植。'),
      actions: <Widget>[TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('知道了'))],
    ),
  );
}

/// 用户主页：资料、关注按钮与该用户发表的主题。
class UserProfilePage extends StatelessWidget {
  const UserProfilePage({super.key, required this.userId});

  final String userId;

  @override
  Widget build(BuildContext context) {
    final state = FeibaScope.of(context);
    final user = state.userById(userId);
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
                if (value == 'block') state.toggleBlockUser(user.id);
              },
              itemBuilder: (context) => <PopupMenuEntry<String>>[
                PopupMenuItem<String>(value: 'block', child: Text(state.isBlocked(user.id) ? '解除屏蔽' : '加入黑名单')),
              ],
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: <Widget>[
          Card(
            margin: const EdgeInsets.fromLTRB(12, 12, 12, 6),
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
                    child: GestureDetector(
                      onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const FollowListPage())),
                      child: _StatItem(value: user.followingCount.toString(), label: '关注'),
                    ),
                  ),
                  Expanded(child: _StatItem(value: user.fansCount.toString(), label: '粉丝')),
                  Expanded(child: _StatItem(value: user.postCount.toString(), label: '回贴')),
                ],
              ),
            ),
          ),
          SectionTitle(isMe ? '我的主题' : 'TA 的主题'),
          if (threads.isEmpty)
            const EmptyState(icon: Icons.article_outlined, message: '还没有发表主题帖')
          else
            ...threads.map((thread) => ThreadCard(
              thread: thread,
              forum: state.forumById(thread.forumId),
              author: user,
              onTap: () {
                Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => ThreadPage(threadId: thread.id)));
              },
              onLike: () => state.toggleLikeThread(thread.id),
              onFavorite: () => state.toggleFavoriteThread(thread.id),
            )),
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
