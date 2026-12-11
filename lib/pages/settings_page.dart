import 'package:flutter/material.dart';

import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'login_page.dart';

/// 设置页：深浅色模式、主题种子色、字号与昵称（均为本地设置）。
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

  Future<void> _editAccount(BuildContext context, FeibaState state) async {
    final bdussController = TextEditingController(text: state.bduss);
    final stokenController = TextEditingController(text: state.stoken);
    final messenger = ScaffoldMessenger.of(context);
    final result = await showDialog<({String bduss, String stoken})>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('连接贴吧账号'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            TextField(controller: bdussController, decoration: const InputDecoration(labelText: 'BDUSS'), maxLines: 2),
            const SizedBox(height: 12),
            TextField(controller: stokenController, decoration: const InputDecoration(labelText: 'STOKEN（可选）'), maxLines: 2),
            const SizedBox(height: 8),
            const Align(alignment: Alignment.centerLeft, child: Text('从浏览器登录贴吧后复制对应 Cookie 填入。仅保存在本次运行内存中。', style: TextStyle(fontSize: 12))),
          ],
        ),
        actions: <Widget>[
          TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('取消')),
          FilledButton(onPressed: () => Navigator.of(context).pop((bduss: bdussController.text, stoken: stokenController.text)), child: const Text('保存并连接')),
        ],
      ),
    );
    bdussController.dispose();
    stokenController.dispose();
    if (result == null) return;
    final connected = await state.connectRemote(bdussInput: result.bduss, stokenInput: result.stoken);
    messenger.showSnackBar(SnackBar(content: Text(connected ? '已连接，推荐流已切换为真实数据' : '连接失败，已回退本地演示数据：${state.remoteError ?? ''}')));
  }

  Future<void> _loginWithWebView(BuildContext context, FeibaState state) async {
    final messenger = ScaffoldMessenger.of(context);
    final credentials = await Navigator.of(context).push<({String bduss, String stoken})>(
      MaterialPageRoute<({String bduss, String stoken})>(builder: (_) => const TiebaLoginPage()),
    );
    if (credentials == null) return;
    final connected = await state.connectRemote(bdussInput: credentials.bduss, stokenInput: credentials.stoken);
    messenger.showSnackBar(SnackBar(content: Text(connected ? '已登录并连接，推荐流已切换为真实数据' : '已获取登录信息但连接失败：${state.remoteError ?? ''}')));
  }

  Future<void> _showAccountOptions(BuildContext context, FeibaState state) async {
    final choice = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('连接贴吧账号'),
        children: <Widget>[
          SimpleDialogOption(onPressed: () => Navigator.of(context).pop('webview'), child: const Text('网页登录（自动获取 BDUSS）')),
          SimpleDialogOption(onPressed: () => Navigator.of(context).pop('manual'), child: const Text('手动填写 BDUSS/STOKEN')),
        ],
      ),
    );
    if (choice == null || !context.mounted) return;
    if (choice == 'webview') {
      await _loginWithWebView(context, state);
    } else {
      await _editAccount(context, state);
    }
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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const ListTile(leading: Icon(Icons.brightness_6_outlined), title: Text('深色模式')),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                  child: SegmentedButton<ThemeMode>(
                    segments: const <ButtonSegment<ThemeMode>>[
                      ButtonSegment<ThemeMode>(value: ThemeMode.system, label: Text('跟随系统')),
                      ButtonSegment<ThemeMode>(value: ThemeMode.light, label: Text('浅色')),
                      ButtonSegment<ThemeMode>(value: ThemeMode.dark, label: Text('深色')),
                    ],
                    selected: <ThemeMode>{state.themeMode},
                    onSelectionChanged: (selection) => state.setThemeMode(selection.first),
                  ),
                ),
                const Divider(height: 1, indent: 16),
                const ListTile(leading: Icon(Icons.palette_outlined), title: Text('主题色')),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 2, 16, 16),
                  child: Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: feibaSeedColors.map((color) {
                      final selected = color == state.seedColor;
                      return GestureDetector(
                        onTap: () => state.setSeedColor(color),
                        child: Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: color,
                            shape: BoxShape.circle,
                            border: Border.all(color: selected ? theme.colorScheme.onSurface : Colors.transparent, width: 2),
                          ),
                          child: selected ? const Icon(Icons.check, color: Colors.white, size: 20) : null,
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
          ),
          const SectionTitle('阅读'),
          Card(
            margin: const EdgeInsets.symmetric(horizontal: 12),
            child: Column(
              children: <Widget>[
                ListTile(
                  leading: const Icon(Icons.format_size),
                  title: const Text('正文字号'),
                  subtitle: Text('当前 ${(state.textScale * 100).round()}%'),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
                  child: Slider(
                    value: state.textScale,
                    min: 0.85,
                    max: 1.3,
                    divisions: 9,
                    label: '${(state.textScale * 100).round()}%',
                    onChanged: state.setTextScale,
                  ),
                ),
              ],
            ),
          ),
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
                  leading: const Icon(Icons.cloud_outlined),
                  title: const Text('账号连接'),
                  subtitle: Text(state.loadingRemote ? '正在连接…' : state.loggedIn ? '已连接 · 真实接口数据' : '未登录 · 点击选择登录方式'),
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
          const SectionTitle('关于'),
          Card(
            margin: const EdgeInsets.symmetric(horizontal: 12),
            child: const ListTile(
              leading: Icon(Icons.info_outline),
              title: Text('Feiba 1.0.0'),
              subtitle: Text('Flutter 版 · Android / Windows 双平台'),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
            child: Text(state.loggedIn ? '当前已接入真实接口：推荐流、主题详情与楼中楼走签名接口；发帖/回帖/收藏帖的远程写入尚未移植。BDUSS/STOKEN 仅保存在本次运行内存。' : '当前未登录：推荐流与主题详情走匿名真实接口，关注、通知与点赞等账号功能需要登录。主题、字号仅保存在本次运行内。', style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
          ),
        ],
      ),
    );
  }
}
