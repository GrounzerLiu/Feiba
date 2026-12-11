import 'package:flutter/material.dart';

import '../models.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';
import 'account_login.dart';

/// 吧签到（对照 TiebaLite oksign）：给已关注的吧逐个签到或一键签到。
class SignPage extends StatefulWidget {
  const SignPage({super.key});

  @override
  State<SignPage> createState() => _SignPageState();
}

class _SignPageState extends State<SignPage> {
  bool _busy = false;

  Future<void> _signOne(FeibaState state, String forumId) async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    final ok = await state.signOneForum(forumId);
    if (!mounted) return;
    setState(() => _busy = false);
    messenger.showSnackBar(SnackBar(content: Text(ok ? '签到成功' : '签到失败：${state.remoteError ?? '请先登录'}')));
  }

  Future<void> _signAll(FeibaState state) async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    final count = await state.signAllFollowed();
    if (!mounted) return;
    setState(() => _busy = false);
    messenger.showSnackBar(SnackBar(content: Text('一键签到完成：成功 $count 个吧')));
  }

  @override
  Widget build(BuildContext context) {
    final state = FeibaScope.of(context);
    final theme = Theme.of(context);
    if (!state.loggedIn) {
      return Scaffold(
        appBar: AppBar(title: const Text('吧签到')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                const EmptyState(icon: Icons.event_available_outlined, message: '登录后可给关注的吧签到'),
                const SizedBox(height: 16),
                FilledButton.icon(onPressed: () => showAccountLoginOptions(context, state), icon: const Icon(Icons.login), label: const Text('去登录')),
              ],
            ),
          ),
        ),
      );
    }
    final followed = state.followedForums;
    return Scaffold(
      appBar: AppBar(
        title: const Text('吧签到'),
        actions: <Widget>[
          TextButton(onPressed: _busy || followed.isEmpty ? null : () => _signAll(state), child: const Text('一键签到')),
        ],
      ),
      body: followed.isEmpty
          ? const EmptyState(icon: Icons.forum_outlined, message: '还没有关注的吧，去吧页面逛逛再回来签到')
          : ListView.separated(
              padding: const EdgeInsets.symmetric(vertical: 8),
              itemCount: followed.length,
              separatorBuilder: (_, _) => const Divider(height: 1, indent: 72),
              itemBuilder: (context, index) {
                final forum = followed[index];
                final firstChar = forum.name.isEmpty ? '?' : forum.name.substring(0, 1);
                return ListTile(
                  leading: CircleAvatar(backgroundColor: Color(forum.colorSeed), child: Text(firstChar, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600))),
                  title: Text(forum.name),
                  subtitle: Text('关注 ${formatCount(forum.memberCount)} · 主题 ${formatCount(forum.threadCount)}', style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                  trailing: FilledButton.tonal(onPressed: _busy ? null : () => _signOne(state, forum.id), child: const Text('签到')),
                );
              },
            ),
    );
  }
}
