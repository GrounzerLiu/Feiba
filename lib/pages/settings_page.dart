import 'package:flutter/material.dart';

import '../state/app_state.dart';
import '../widgets/common.dart';
import 'about_page.dart';
import 'account_login.dart';
import 'account_manage_page.dart';
import 'block_settings_page.dart';
import 'habit_settings_page.dart';
import 'theme_settings_page.dart';

/// 设置页：外观、阅读习惯、账号、屏蔽与关于入口（对照 TiebaLite SettingsPage 菜单结构）。
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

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

  Future<void> _showAccountOptions(BuildContext context, FeibaState state) async {
    await showAccountLoginOptions(context, state);
  }

  @override
  Widget build(BuildContext context) {
    final state = FeibaScope.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('设置')),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: <Widget>[
          const SectionTitle('外观'),
          Card(
            margin: const EdgeInsets.symmetric(horizontal: 12),
            child: ListTile(
              leading: const Icon(Icons.palette_outlined),
              title: const Text('主题'),
              subtitle: const Text('深色模式与主题色'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const ThemeSettingsPage())),
            ),
          ),
          const SectionTitle('阅读'),
          Card(
            margin: const EdgeInsets.symmetric(horizontal: 12),
            child: ListTile(
              leading: const Icon(Icons.menu_book_outlined),
              title: const Text('阅读习惯'),
              subtitle: const Text('字号、默认排序与图片加载'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const HabitSettingsPage())),
            ),
          ),
          const SectionTitle('账号'),
          Card(
            margin: const EdgeInsets.symmetric(horizontal: 12),
            child: Column(
              children: <Widget>[
                ListTile(
                  leading: const Icon(Icons.manage_accounts_outlined),
                  title: const Text('账号管理'),
                  subtitle: Text(state.loggedIn ? '当前账号：${state.currentUser.name}' : '未登录'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const AccountManagePage())),
                ),
                const Divider(height: 1, indent: 56),
                ListTile(
                  leading: const Icon(Icons.person_outline),
                  title: const Text('昵称'),
                  subtitle: Text(state.loggedIn ? state.currentUser.name : '未登录'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: state.loggedIn ? () => _editNickname(context, state) : null,
                ),
                const Divider(height: 1, indent: 56),
                ListTile(
                  leading: const Icon(Icons.cloud_outlined),
                  title: const Text('账号连接'),
                  subtitle: Text(state.loadingRemote ? '正在连接…' : state.loggedIn ? '已连接 · 真实接口数据' : (state.restoreMessage.isEmpty ? '未登录 · 点击选择登录方式' : '未登录 · ${state.restoreMessage}')),
                  trailing: state.loggedIn ? const Icon(Icons.check_circle_outline) : const Icon(Icons.chevron_right),
                  onTap: () => _showAccountOptions(context, state),
                ),
                if (state.loggedIn)
                  ListTile(
                    leading: const Icon(Icons.link_off),
                    title: const Text('断开连接'),
                    subtitle: const Text('回到本地演示数据'),
                    onTap: () {
                      state.disconnectRemote();
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('已断开，回到本地演示数据')));
                    },
                  ),
              ],
            ),
          ),
          const SectionTitle('屏蔽'),
          Card(
            margin: const EdgeInsets.symmetric(horizontal: 12),
            child: ListTile(
              leading: const Icon(Icons.block_outlined),
              title: const Text('屏蔽设置'),
              subtitle: const Text('屏蔽列表与隐藏规则'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const BlockSettingsPage())),
            ),
          ),
          const SectionTitle('关于'),
          Card(
            margin: const EdgeInsets.symmetric(horizontal: 12),
            child: ListTile(
              leading: const Icon(Icons.info_outline),
              title: const Text('关于'),
              subtitle: const Text('Feiba 1.0.0 · Flutter 版'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const AboutPage())),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(state.loggedIn ? '当前已接入真实接口：推荐流、主题详情与楼中楼走签名接口；发帖/回帖/收藏帖的远程写入尚未移植。BDUSS/STOKEN 保存在本机应用数据中，退出登录时清除。${state.syncMessage}' : '当前未登录：推荐流与主题详情走匿名真实接口，关注、通知与点赞等账号功能需要登录。主题、字号仅保存在本次运行内。', style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                  const SizedBox(height: 6),
                  FutureBuilder<String>(future: state.credentialStoreDiagnostic(), builder: (context, snapshot) => Text(snapshot.data ?? '凭据存储检查中…', style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant))),
                ],
              ),
          ),
        ],
      ),
    );
  }
}
