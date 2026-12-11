import 'package:flutter/material.dart';

import '../state/app_state.dart';
import '../widgets/common.dart';
import 'about_page.dart';
import 'account_login.dart';
import 'account_manage_page.dart';
import 'block_settings_page.dart';
import 'custom_settings_page.dart';
import 'habit_settings_page.dart';
import 'more_settings_page.dart';
import 'oksign_settings_page.dart';

/// 设置页：当前账号与屏蔽/自定义/阅读习惯/一键签到/更多入口（对照 TiebaLite SettingsPage 菜单）。
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final state = FeibaScope.of(context);
    final theme = Theme.of(context);
    Widget row(IconData icon, String title, String summary, VoidCallback onTap) {
      return ListTile(
        leading: Icon(icon),
        title: Text(title),
        subtitle: Text(summary),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('设置')),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: <Widget>[
          const SizedBox(height: 12),
          Card(
            margin: const EdgeInsets.symmetric(horizontal: 12),
            child: ListTile(
              leading: state.loggedIn ? UserAvatar(user: state.currentUser) : const CircleAvatar(child: Icon(Icons.person_outline)),
              title: Text(state.loggedIn ? state.currentUser.name : '未登录'),
              subtitle: Text(state.loggedIn ? '当前账号：${state.currentUser.name}' : '未登录'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                if (state.loggedIn) {
                  Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const AccountManagePage()));
                } else {
                  showAccountLoginOptions(context, state);
                }
              },
            ),
          ),
          const SizedBox(height: 12),
          Card(
            margin: const EdgeInsets.symmetric(horizontal: 12),
            child: Column(
              children: <Widget>[
                row(Icons.block_outlined, '屏蔽设置', '屏蔽列表与隐藏规则', () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const BlockSettingsPage()))),
                row(Icons.brush_outlined, '自定义设置', '字体大小、深色主题与应用图标', () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const CustomSettingsPage()))),
                row(Icons.dashboard_outlined, '阅读习惯', '排序、图片加载与启动页', () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const HabitSettingsPage()))),
                row(Icons.rocket_launch_outlined, '一键签到', '慢速签到、自动签到与签到时间', () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const OksignSettingsPage()))),
                row(Icons.tune_outlined, '更多设置', '网页打开方式与图片缓存', () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const MoreSettingsPage()))),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Card(
            margin: const EdgeInsets.symmetric(horizontal: 12),
            child: ListTile(
              leading: const Icon(Icons.info_outline),
              title: const Text('关于'),
              subtitle: const Text('版本 1.0.0'),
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
