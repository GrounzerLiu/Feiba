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
                const Divider(height: 1, indent: 56),
                SwitchListTile(
                  secondary: const Icon(Icons.visibility_off_outlined),
                  title: const Text('无痕模式'),
                  subtitle: const Text('无痕模式下不记录浏览历史'),
                  value: state.incognitoMode,
                  onChanged: state.setIncognitoMode,
                ),
                const Divider(height: 1, indent: 56),
                SwitchListTile(
                  secondary: const Icon(Icons.hide_image_outlined),
                  title: const Text('隐藏媒体'),
                  value: state.hideMedia,
                  onChanged: state.setHideMedia,
                ),
                const Divider(height: 1, indent: 56),
                const ListTile(leading: Icon(Icons.launch_outlined), title: Text('默认启动页')),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                  child: SegmentedButton<int>(
                    segments: const <ButtonSegment<int>>[
                      ButtonSegment<int>(value: 0, label: Text('首页')),
                      ButtonSegment<int>(value: 1, label: Text('动态')),
                      ButtonSegment<int>(value: 2, label: Text('消息')),
                    ],
                    selected: <int>{state.defaultStartPage},
                    onSelectionChanged: (selection) => state.setDefaultStartPage(selection.first),
                  ),
                ),
                const Divider(height: 1, indent: 56),
                const ListTile(leading: Icon(Icons.smart_button_outlined), title: Text('吧内悬浮按钮功能')),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  child: SegmentedButton<String>(
                    segments: const <ButtonSegment<String>>[
                      ButtonSegment<String>(value: 'post', label: Text('发帖')),
                      ButtonSegment<String>(value: 'refresh', label: Text('刷新')),
                      ButtonSegment<String>(value: 'back_to_top', label: Text('回到顶部')),
                      ButtonSegment<String>(value: 'hide', label: Text('隐藏')),
                    ],
                    selected: <String>{state.forumFabFunction},
                    onSelectionChanged: (selection) => state.setForumFabFunction(selection.first),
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
