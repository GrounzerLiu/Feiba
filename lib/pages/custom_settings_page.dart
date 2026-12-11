import 'package:flutter/material.dart';

import '../state/app_state.dart';
import '../widgets/common.dart';

/// 自定义设置：字体大小、夜间模式与应用图标（对照 TiebaLite CustomSettingsPage；
/// 应用图标切换为 Android 启动图标配置，桌面端暂不支持）。
class CustomSettingsPage extends StatelessWidget {
  const CustomSettingsPage({super.key});

  Future<void> _showFontSizeDialog(BuildContext context, FeibaState state) async {
    var value = state.textScale;
    await showDialog<void>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('字体大小'),
          content: Slider(
            value: value,
            min: 0.85,
            max: 1.3,
            divisions: 9,
            label: '${(value * 100).round()}%',
            onChanged: (next) {
              setDialogState(() => value = next);
              state.setTextScale(next);
            },
          ),
          actions: <Widget>[
            FilledButton(onPressed: () => Navigator.of(context).pop(), child: const Text('完成')),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = FeibaScope.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('自定义设置')),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: <Widget>[
          const SectionTitle('自定义'),
          Card(
            margin: const EdgeInsets.symmetric(horizontal: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                ListTile(
                  leading: const Icon(Icons.font_download_outlined),
                  title: const Text('字体大小'),
                  subtitle: Text('当前 ${(state.textScale * 100).round()}%'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _showFontSizeDialog(context, state),
                ),
                const Divider(height: 1, indent: 56),
                const ListTile(leading: Icon(Icons.brightness_2_outlined), title: Text('夜间模式')),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                  child: SegmentedButton<bool>(
                    segments: const <ButtonSegment<bool>>[
                      ButtonSegment<bool>(value: false, label: Text('深灰')),
                      ButtonSegment<bool>(value: true, label: Text('纯黑')),
                    ],
                    selected: <bool>{state.amoledDark},
                    onSelectionChanged: (selection) => state.setAmoledDark(selection.first),
                  ),
                ),
                const Divider(height: 1, indent: 56),
                const ListTile(
                  leading: Icon(Icons.apps_outlined),
                  title: Text('应用图标'),
                  subtitle: Text('桌面端暂不支持切换启动图标'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
