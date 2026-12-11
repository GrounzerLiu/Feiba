import 'package:flutter/material.dart';

import '../state/app_state.dart';
import '../widgets/common.dart';
import 'profile_page.dart';

/// 屏蔽列表：已屏蔽的用户及其解除操作（对照 TiebaLite BlockListPage）。
class BlockListPage extends StatelessWidget {
  const BlockListPage({super.key});

  @override
  Widget build(BuildContext context) {
    final state = FeibaScope.of(context);
    final users = state.users.where((user) => state.isBlocked(user.id)).toList();
    return Scaffold(
      appBar: AppBar(title: const Text('屏蔽列表')),
      body: users.isEmpty
          ? const EmptyState(icon: Icons.block_outlined, message: '屏蔽列表为空')
          : ListView(
              padding: const EdgeInsets.only(bottom: 24),
              children: users.map((user) => ListTile(
                leading: UserAvatar(user: user),
                title: Text(user.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                subtitle: Text(user.signature, maxLines: 1, overflow: TextOverflow.ellipsis),
                trailing: TextButton(onPressed: () => state.toggleBlockUser(user.id), child: const Text('解除屏蔽')),
                onTap: () {
                  Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => UserProfilePage(userId: user.id)));
                },
              )).toList(),
            ),
    );
  }
}
