import 'package:flutter/material.dart';

import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';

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
            child: ListTile(
              leading: const Icon(Icons.person_outline),
              title: const Text('昵称'),
              subtitle: Text(state.currentUser.name),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _editNickname(context, state),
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
            child: Text('当前版本使用本地种子数据演示，未接入真实贴吧账号与服务器。主题、字号与互动状态仅保存在本次运行内。', style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
          ),
        ],
      ),
    );
  }
}
