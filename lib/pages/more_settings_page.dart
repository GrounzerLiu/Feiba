import 'package:flutter/material.dart';

import '../state/app_state.dart';
import '../widgets/common.dart';
import '../widgets/network_image.dart';
import 'about_page.dart';

/// 更多设置：更新检查、网页打开方式与图片缓存（对照 TiebaLite MoreSettingsPage）。
class MoreSettingsPage extends StatefulWidget {
  const MoreSettingsPage({super.key});

  @override
  State<MoreSettingsPage> createState() => _MoreSettingsPageState();
}

class _MoreSettingsPageState extends State<MoreSettingsPage> {
  String _cacheSize = '0.0B';

  @override
  void initState() {
    super.initState();
    FeibaNetworkImage.cacheSizeBytes().then((bytes) {
      if (mounted) setState(() => _cacheSize = _formatBytes(bytes));
    });
  }

  String _formatBytes(int bytes) {
    if (bytes < 1024) return '${bytes}B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)}KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)}MB';
  }

  @override
  Widget build(BuildContext context) {
    final state = FeibaScope.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('更多设置')),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: <Widget>[
          const SectionTitle('更多'),
          Card(
            margin: const EdgeInsets.symmetric(horizontal: 12),
            child: Column(
              children: <Widget>[
                SwitchListTile(
                  secondary: const Icon(Icons.bug_report_outlined),
                  title: const Text('接收自动构建版本更新'),
                  subtitle: const Text('接收自动构建版本更新'),
                  value: state.checkCiUpdate,
                  onChanged: state.setCheckCiUpdate,
                ),
                const Divider(height: 1, indent: 56),
                SwitchListTile(
                  secondary: const Icon(Icons.language_outlined),
                  title: const Text('使用内置网页打开链接'),
                  subtitle: Text(state.useWebview ? '链接在应用内网页打开' : '链接在系统浏览器打开'),
                  value: state.useWebview,
                  onChanged: state.setUseWebview,
                ),
                const Divider(height: 1, indent: 56),
                SwitchListTile(
                  secondary: const Icon(Icons.open_in_browser_outlined),
                  title: const Text('使用自定义标签页打开链接'),
                  subtitle: const Text('内置网页关闭时生效'),
                  value: state.useCustomTabs,
                  onChanged: state.useWebview ? null : state.setUseCustomTabs,
                ),
                const Divider(height: 1, indent: 56),
                ListTile(
                  leading: const Icon(Icons.offline_bolt_outlined),
                  title: const Text('清除图片缓存'),
                  subtitle: Text('当前缓存大小：$_cacheSize'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    FeibaNetworkImage.clearImageCache();
                    setState(() => _cacheSize = '0.0B');
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('图片缓存已清除')));
                  },
                ),
                const Divider(height: 1, indent: 56),
                ListTile(
                  leading: const Icon(Icons.link_outlined),
                  title: const Text('默认打开方式'),
                  subtitle: const Text('在系统设置中管理默认打开链接的方式'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('请在系统设置中管理默认打开方式'))),
                ),
                const Divider(height: 1, indent: 56),
                ListTile(
                  leading: const Icon(Icons.info_outline),
                  title: const Text('关于'),
                  subtitle: const Text('版本 1.0.0'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const AboutPage())),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
