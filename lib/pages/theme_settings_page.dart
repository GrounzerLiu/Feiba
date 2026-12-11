import 'package:flutter/material.dart';

import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// 外观设置：深色模式与主题种子色（对照 TiebaLite AppThemePage）。
class ThemeSettingsPage extends StatelessWidget {
  const ThemeSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final state = FeibaScope.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('主题')),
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
        ],
      ),
    );
  }
}
