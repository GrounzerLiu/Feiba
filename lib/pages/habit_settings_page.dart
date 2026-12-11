import 'package:flutter/material.dart';

import '../state/app_state.dart';
import '../widgets/common.dart';

/// 阅读习惯：字号、默认排序与图片加载方式（对照 TiebaLite HabitSettingsPage）。
class HabitSettingsPage extends StatelessWidget {
  const HabitSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final state = FeibaScope.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('阅读习惯')),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: <Widget>[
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
          const SectionTitle('列表'),
          Card(
            margin: const EdgeInsets.symmetric(horizontal: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const ListTile(leading: Icon(Icons.sort), title: Text('默认排序')),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                  child: SegmentedButton<int>(
                    segments: const <ButtonSegment<int>>[
                      ButtonSegment<int>(value: 0, label: Text('回复时间')),
                      ButtonSegment<int>(value: 1, label: Text('发表时间')),
                    ],
                    selected: <int>{state.defaultSortType},
                    onSelectionChanged: (selection) => state.setDefaultSortType(selection.first),
                  ),
                ),
                const Divider(height: 1, indent: 16),
                const ListTile(leading: Icon(Icons.image_outlined), title: Text('图片加载方式')),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  child: SegmentedButton<int>(
                    segments: const <ButtonSegment<int>>[
                      ButtonSegment<int>(value: 0, label: Text('智能原图')),
                      ButtonSegment<int>(value: 1, label: Text('智能加载')),
                      ButtonSegment<int>(value: 2, label: Text('全部原图')),
                      ButtonSegment<int>(value: 3, label: Text('不加载图片')),
                    ],
                    selected: <int>{state.imageLoadType},
                    onSelectionChanged: (selection) => state.setImageLoadType(selection.first),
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
