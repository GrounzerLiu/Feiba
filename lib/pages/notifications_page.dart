import 'package:flutter/material.dart';

import '../models.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';
import 'profile_page.dart';
import 'thread_page.dart';

/// 通知页：回复 / @ / 赞三类消息（对照 TiebaLite NotificationsPage）。
class NotificationsPage extends StatelessWidget {
  const NotificationsPage({super.key});

  IconData _iconFor(NotificationKind kind) {
    return switch (kind) {
      NotificationKind.reply => Icons.mode_comment_outlined,
      NotificationKind.at => Icons.alternate_email,
      NotificationKind.agree => Icons.favorite_border,
      NotificationKind.system => Icons.notifications_outlined,
    };
  }

  @override
  Widget build(BuildContext context) {
    final state = FeibaScope.of(context);
    final scheme = Theme.of(context).colorScheme;
    final items = state.notifications;
    return Scaffold(
      appBar: AppBar(title: const Text('通知')),
      body: Column(
        children: <Widget>[
          if (state.loadingRemote) const LinearProgressIndicator(),
          Expanded(
            child: items.isEmpty
                ? const EmptyState(icon: Icons.notifications_none, message: '暂无通知')
                : ListView.separated(
                    padding: const EdgeInsets.only(bottom: 16),
                    itemCount: items.length,
                    separatorBuilder: (_, _) => const Divider(height: 1, indent: 72),
                    itemBuilder: (context, index) {
                      final item = items[index];
                      final fromUser = item.fromUserId == null ? null : state.userById(item.fromUserId!);
                      final subtitle = item.content.isEmpty ? relativeTime(item.createdAt) : '${item.content} · ${relativeTime(item.createdAt)}';
                      return ListTile(
                        leading: fromUser != null ? UserAvatar(user: fromUser, radius: 20) : CircleAvatar(child: Icon(_iconFor(item.kind), size: 18)),
                        title: Text(item.title, maxLines: 2, overflow: TextOverflow.ellipsis),
                        subtitle: Text(subtitle, maxLines: 2, overflow: TextOverflow.ellipsis),
                        trailing: item.read ? null : Container(width: 8, height: 8, decoration: BoxDecoration(color: scheme.primary, shape: BoxShape.circle)),
                        onTap: () {
                          final threadId = item.threadId;
                          if (threadId != null && threadId.isNotEmpty && state.threads.any((thread) => thread.id == threadId)) {
                            Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => ThreadPage(threadId: threadId)));
                          } else if (item.fromUserId != null) {
                            Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => UserProfilePage(userId: item.fromUserId!)));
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
