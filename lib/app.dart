import 'package:flutter/material.dart';

import 'pages/forums_page.dart';
import 'pages/home_page.dart';
import 'pages/profile_page.dart';
import 'repositories/tieba_repository.dart';
import 'state/app_state.dart';
import 'theme.dart';

/// Feiba 根组件：注入仓库与状态，组装 MaterialApp 与底部导航外壳。
class FeibaApp extends StatefulWidget {
  const FeibaApp({super.key, this.repository});

  /// 可注入仓库（测试可传种子仓库的自定义数据）。默认使用本地种子数据实现。
  final TiebaRepository? repository;

  @override
  State<FeibaApp> createState() => _FeibaAppState();
}

class _FeibaAppState extends State<FeibaApp> {
  late final FeibaState _state = FeibaState(widget.repository ?? SeedTiebaRepository());

  @override
  void dispose() {
    _state.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FeibaScope(
      notifier: _state,
      child: ListenableBuilder(
        listenable: _state,
        builder: (context, _) => MaterialApp(
          title: 'Feiba',
          debugShowCheckedModeBanner: false,
          theme: buildFeibaTheme(brightness: Brightness.light, seedColor: _state.seedColor),
          darkTheme: buildFeibaTheme(brightness: Brightness.dark, seedColor: _state.seedColor),
          themeMode: _state.themeMode,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(_state.textScale)),
            child: child ?? const SizedBox.shrink(),
          ),
          home: const FeibaShell(),
        ),
      ),
    );
  }
}

/// 主外壳：首页 / 吧 / 我的 三个一级页面，IndexedStack 保活各页状态。
class FeibaShell extends StatefulWidget {
  const FeibaShell({super.key});

  @override
  State<FeibaShell> createState() => _FeibaShellState();
}

class _FeibaShellState extends State<FeibaShell> {
  int _index = 0;

  static const List<Widget> _pages = <Widget>[HomePage(), ForumsPage(), ProfilePage()];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _index, children: _pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (index) => setState(() => _index = index),
        destinations: const <NavigationDestination>[
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: '首页'),
          NavigationDestination(icon: Icon(Icons.forum_outlined), selectedIcon: Icon(Icons.forum), label: '吧'),
          NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: '我的'),
        ],
      ),
    );
  }
}
