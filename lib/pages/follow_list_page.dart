import 'package:flutter/material.dart';

import '../state/app_state.dart';
import '../widgets/common.dart';
import 'profile_page.dart';

/// 关注列表：已加载用户中已关注的账号（对照 TiebaLite FollowListPage）。
class FollowListPage extends StatelessWidget {
  const FollowListPage({super.key, this.title = '关注列表'});

  final String title;

  @override
  Widget build(BuildContext context) {
    final state = FeibaScope.of(context);
    final theme = Theme.of(context);
    final users = state.users.where((user) => user.isFollowing && user.id != state.currentUserId).toList();
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: users.isEmpty
          ? const EmptyState(icon: Icons.person_add_outlined, message: '还没有关注的用户')
          : ListView(
              padding: const EdgeInsets.only(bottom: 24),
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
                  child: Text('共 ${users.length} 个关注', style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                ),
                ...users.map((user) => ListTile(
                  leading: UserAvatar(user: user),
                  title: Text(user.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                  subtitle: Text(user.signature, maxLines: 1, overflow: TextOverflow.ellipsis),
                  trailing: TextButton(onPressed: () => state.toggleFollowUser(user.id), child: const Text('取消关注')),
                  onTap: () {
                    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => UserProfilePage(userId: user.id)));
                  },
                )),
              ],
            ),
    );
  }
}
