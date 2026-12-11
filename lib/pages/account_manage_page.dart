import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../state/app_state.dart';
import '../widgets/common.dart';
import 'account_login.dart';

/// 账号管理：切换账号、复制 BDUSS 与断开连接（对照 TiebaLite AccountManagePage）。
class AccountManagePage extends StatelessWidget {
  const AccountManagePage({super.key});

  Future<void> _editNickname(BuildContext context, FeibaState state) async {
    final controller = TextEditingController(text: state.currentUser.name);
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('修改昵称'),
        content: TextField(controller: controller, autofocus: true, decoration: const InputDecoration(labelText: '昵称')),
        actions: <Widget>[
          TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('取消')),
          FilledButton(onPressed: () => Navigator.of(context).pop(controller.text), child: const Text('保存')),
        ],
      ),
    );
    controller.dispose();
    if (name == null || !context.mounted) return;
    state.renameCurrentUser(name);
  }

  @override
  Widget build(BuildContext context) {
    final state = FeibaScope.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('账号管理')),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: <Widget>[
          const SectionTitle('账号'),
          Card(
            margin: const EdgeInsets.symmetric(horizontal: 12),
            child: Column(
              children: <Widget>[
                ListTile(
                  leading: const Icon(Icons.person_outline),
                  title: const Text('昵称'),
                  subtitle: Text(state.loggedIn ? state.currentUser.name : '未登录'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: state.loggedIn ? () => _editNickname(context, state) : null,
                ),
                const Divider(height: 1, indent: 56),
                ListTile(
                  leading: const Icon(Icons.switch_account_outlined),
                  title: const Text('切换账号'),
                  subtitle: Text(state.loggedIn ? '当前账号：${state.currentUser.name}' : '未登录'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => showAccountLoginOptions(context, state),
                ),
                const Divider(height: 1, indent: 56),
                ListTile(
                  leading: const Icon(Icons.copy_outlined),
                  title: const Text('复制 BDUSS'),
                  subtitle: const Text('点击复制当前登录凭据'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: state.bduss.isEmpty
                      ? null
                      : () async {
                          await Clipboard.setData(ClipboardData(text: state.bduss));
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('已复制 BDUSS')));
                          }
                        },
                ),
                if (state.loggedIn) ...<Widget>[
                  const Divider(height: 1, indent: 56),
                  ListTile(
                    leading: const Icon(Icons.link_off),
                    title: const Text('断开连接'),
                    subtitle: const Text('回到本地演示数据'),
                    onTap: () {
                      state.disconnectRemote();
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('已断开，回到本地演示数据')));
                      Navigator.of(context).pop();
                    },
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
