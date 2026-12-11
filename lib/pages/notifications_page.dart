import 'dart:async';

import 'package:flutter/material.dart';

import '../models.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';
import 'search_page.dart';
import 'thread_page.dart';

/// 消息页：回复我的/提到我的两页（对照 TiebaLite NotificationsPage 的 TabRow，
/// 每页对应一个 NotificationsListPage 类型；点开条目打开主题详情）。
class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key});

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> with SingleTickerProviderStateMixin {
  late final TabController _tabController = TabController(length: 2, vsync: this);

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Widget _list(BuildContext context, FeibaState state, NotificationKind kind) {
    final theme = Theme.of(context);
    final items = state.notifications.where((item) => item.kind == kind).toList();
    if (items.isEmpty) {
      return EmptyState(icon: Icons.notifications_none_outlined, message: state.remoteMode ? '暂无通知' : '登录后可查看通知');
    }
    return RefreshIndicator(
      onRefresh: () async {
        if (state.remoteMode) await state.refreshNotifications();
      },
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: items.length,
      separatorBuilder: (_, _) => const Divider(height: 1, indent: 72),
      itemBuilder: (context, index) {
        final item = items[index];
        final sender = state.userById(item.fromUserId ?? '');
        if (state.isBlocked(sender.id)) {
          return ListTile(
            leading: UserAvatar(user: sender, radius: 20),
            title: Text(item.title, maxLines: 1, overflow: TextOverflow.ellipsis),
            subtitle: const Text('对方已被屏蔽', maxLines: 1, overflow: TextOverflow.ellipsis),
          );
        }
        final scheme = theme.colorScheme;
        return ListTile(
          leading: UserAvatar(user: sender, radius: 20),
          title: Text(item.title, maxLines: 1, overflow: TextOverflow.ellipsis),
          subtitle: Text(item.content, maxLines: 2, overflow: TextOverflow.ellipsis),
          trailing: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              Text(relativeTime(item.createdAt), style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
              if (!item.read) ...<Widget>[const SizedBox(height: 6), Container(width: 8, height: 8, decoration: BoxDecoration(color: scheme.error, shape: BoxShape.circle))],
            ],
          ),
          onTap: () {
            state.markAllNotificationsRead();
            final threadId = item.threadId;
            if (threadId != null && threadId.isNotEmpty) {
              unawaited(state.ensureThreadLoaded(threadId));
              Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => ThreadPage(threadId: threadId)));
            }
          },
        );
      },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = FeibaScope.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('消息'),
        actions: <Widget>[
          IconButton(
            tooltip: '搜索',
            icon: const Icon(Icons.search),
            onPressed: () {
              Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const SearchPage()));
            },
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          tabs: const <Widget>[Tab(text: '回复我的'), Tab(text: '提到我的')],
        ),
      ),
      body: Column(
        children: <Widget>[
          if (state.loadingRemote) const LinearProgressIndicator(),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: <Widget>[
                _list(context, state, NotificationKind.reply),
                _list(context, state, NotificationKind.at),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
