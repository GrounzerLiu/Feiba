import 'package:flutter/material.dart';

import '../state/app_state.dart';
import '../widgets/common.dart';
import 'block_list_page.dart';

/// 屏蔽设置：屏蔽列表入口与隐藏被屏蔽内容开关（对照 TiebaLite BlockSettingsPage）。
class BlockSettingsPage extends StatelessWidget {
  const BlockSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final state = FeibaScope.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('屏蔽设置')),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: <Widget>[
          const SectionTitle('屏蔽'),
          Card(
            margin: const EdgeInsets.symmetric(horizontal: 12),
            child: Column(
              children: <Widget>[
                ListTile(
                  leading: const Icon(Icons.block_outlined),
                  title: const Text('屏蔽列表'),
                  subtitle: Text('共 ${state.blockedUserIds.length} 人'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const BlockListPage())),
                ),
                const Divider(height: 1, indent: 56),
                SwitchListTile(
                  secondary: const Icon(Icons.visibility_off_outlined),
                  title: const Text('隐藏被屏蔽的内容'),
                  value: state.hideBlockedContent,
                  onChanged: state.setHideBlockedContent,
                ),
                const Divider(height: 1, indent: 56),
                SwitchListTile(
                  secondary: const Icon(Icons.view_list_outlined),
                  title: const Text('只显示已关注吧的主题'),
                  value: state.showFollowedOnly,
                  onChanged: state.setShowFollowedOnly,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
