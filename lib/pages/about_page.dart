import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../state/app_state.dart';

import 'webview_page.dart';

/// 关于页：版本、源码链接与简介（对照 TiebaLite AboutPage）。
class AboutPage extends StatelessWidget {
  const AboutPage({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('关于')),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: <Widget>[
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 20, 16, 8),
            child: Center(child: Icon(Icons.forum_outlined, size: 56)),
          ),
          const Center(child: Text('Feiba 1.0.0', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700))),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              'Feiba 是参考 TiebaLite 产品形态的 Flutter 复刻版（Android 与 Windows 双平台），当前接入贴吧真实 JSON 接口：推荐流、主题详情、楼中楼、点赞、关注、收藏、搜索与notifications。',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(height: 1.6, color: theme.colorScheme.onSurfaceVariant),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            margin: const EdgeInsets.symmetric(horizontal: 12),
            child: Column(
              children: <Widget>[
                ListTile(
                  leading: const Icon(Icons.code_outlined),
                  title: const Text('源码地址'),
                  subtitle: const Text('TiebaLite', maxLines: 1, overflow: TextOverflow.ellipsis),
                  trailing: const Icon(Icons.open_in_new_outlined),
                  onTap: () {
                    final state = FeibaScope.of(context);
                    const url = 'https://github.com/zzc10086/TiebaLite';
                    if (state.useWebview) {
                      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const WebViewPage(initialUrl: url)));
                    } else {
                      launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
                    }
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
