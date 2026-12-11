import 'dart:async';

import 'package:flutter/material.dart';

import '../models.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';
import 'thread_page.dart';

/// 通知页：全部/回复/@/赞分类筛选，点开条目自动标记已读并打开主题。
class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key});

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  int _filter = 0;

  NotificationKind? get _kind => switch (_filter) {
        1 => NotificationKind.reply,
        2 => NotificationKind.at,
        3 => NotificationKind.agree,
        _ => null,
      };

  @override
  Widget build(BuildContext context) {
    final state = FeibaScope.of(context);
    final theme = Theme.of(context);
    final kind = _kind;
    final items = kind == null ? state.notifications : state.notifications.where((item) => item.kind == kind).toList();
    int countOf(NotificationKind? value) => value == null ? state.notifications.length : state.notifications.where((item) => item.kind == value).length;
    return Scaffold(
      appBar: AppBar(
        title: const Text('通知'),
        actions: <Widget>[
          IconButton(tooltip: '全部标记已读', icon: const Icon(Icons.done_all), onPressed: state.markAllNotificationsRead),
        ],
      ),
      body: Column(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
            child: Wrap(
              spacing: 8,
              children: <Widget>[
                ChoiceChip(label: Text('全部 (${countOf(null)})'), selected: _filter == 0, onSelected: (_) => setState(() => _filter = 0)),
                ChoiceChip(label: Text('回复 (${countOf(NotificationKind.reply)})'), selected: _filter == 1, onSelected: (_) => setState(() => _filter = 1)),
                ChoiceChip(label: Text('@我 (${countOf(NotificationKind.at)})'), selected: _filter == 2, onSelected: (_) => setState(() => _filter = 2)),
                ChoiceChip(label: Text('点赞 (${countOf(NotificationKind.agree)})'), selected: _filter == 3, onSelected: (_) => setState(() => _filter = 3)),
              ],
            ),
          ),
          Expanded(
            child: items.isEmpty
                ? EmptyState(icon: Icons.notifications_none_outlined, message: state.remoteMode ? '暂无通知' : '登录后可查看通知')
                : ListView.separated(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: items.length,
                    separatorBuilder: (_, _) => const Divider(height: 1, indent: 72),
                    itemBuilder: (context, index) {
                      final item = items[index];
                      final sender = state.userById(item.fromUserId ?? '');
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
          ),
        ],
      ),
    );
  }
}
