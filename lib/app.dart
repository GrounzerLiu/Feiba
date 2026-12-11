import 'dart:async';

import 'package:flutter/material.dart';

import 'pages/explore_page.dart';
import 'pages/home_page.dart';
import 'pages/notifications_page.dart';
import 'pages/profile_page.dart';
import 'repositories/empty_repository.dart';
import 'repositories/tieba_repository.dart';
import 'state/app_state.dart';
import 'theme.dart';

/// Feiba 根组件：注入仓库与状态，组装 MaterialApp 与底部导航外壳。
class FeibaApp extends StatefulWidget {
  const FeibaApp({super.key, this.repository});

  /// 可注入仓库（测试可传种子仓库）。默认空仓库：未登录时为空状态加登录引导，不显示假数据。
  final TiebaRepository? repository;

  @override
  State<FeibaApp> createState() => _FeibaAppState();
}

class _FeibaAppState extends State<FeibaApp> {
  late final FeibaState _state = FeibaState(widget.repository ?? const EmptyTiebaRepository());

  @override
  void initState() {
    super.initState();
    unawaited(_restoreCredentials());
  }

  Future<void> _restoreCredentials() async {
    try {
      final saved = await _state.readStoredCredentials();
      if (saved.bduss.isEmpty) {
        if (mounted) _state.setRestoreMessage('未找到保存的登录凭据');
        return;
      }
      if (!mounted) return;
      _state.restorePersistedCredentials(bdussInput: saved.bduss, stokenInput: saved.stoken, uidInput: saved.uid);
      final ok = await _state.connectRemote(bdussInput: saved.bduss, stokenInput: saved.stoken, uidInput: saved.uid);
      if (mounted) {
        _state.setRestoreMessage(ok ? '已自动恢复登录' : '保存的凭据连接失败：${_state.remoteError ?? ''}');
      }
    } catch (error) {
      if (mounted) _state.setRestoreMessage('读取保存凭据失败：$error');
    }
  }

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
          darkTheme: buildFeibaTheme(brightness: Brightness.dark, seedColor: _state.seedColor).copyWith(scaffoldBackgroundColor: _state.amoledDark ? Colors.black : null, canvasColor: _state.amoledDark ? Colors.black : null),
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

/// 主外壳：首页 / 探索 / 通知 / 我的 四个一级页面（对照 TiebaLite 4.0 MainPage），IndexedStack 保活。宽窗口用 NavigationRail，紧凑窗口用底部 NavigationBar。
class FeibaShell extends StatefulWidget {
  const FeibaShell({super.key});

  @override
  State<FeibaShell> createState() => _FeibaShellState();
}

class _FeibaShellState extends State<FeibaShell> {
  int _index = 0;
  bool _shellInitialized = false;

  static const List<Widget> _pages = <Widget>[HomePage(), ExplorePage(), NotificationsPage(), ProfilePage()];

  @override
  Widget build(BuildContext context) {
    final state = FeibaScope.of(context);
    if (!_shellInitialized) {
      _shellInitialized = true;
      _index = state.defaultStartPage.clamp(0, 3);
    }
    final unread = state.unreadNotificationCount;
    final destinations = <NavigationDestination>[
      const NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: '首页'),
      const NavigationDestination(icon: Icon(Icons.explore_outlined), selectedIcon: Icon(Icons.explore), label: '动态'),
      NavigationDestination(
        icon: Badge(isLabelVisible: unread > 0, label: Text(unread > 99 ? '99+' : '$unread'), child: const Icon(Icons.notifications_outlined)),
        selectedIcon: Badge(isLabelVisible: unread > 0, label: Text(unread > 99 ? '99+' : '$unread'), child: const Icon(Icons.notifications)),
        label: '消息',
      ),
      const NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: '我'),
    ];
    void onSelected(int index) {
      setState(() => _index = index);
      if (index == 2) state.markAllNotificationsRead();
    }

    final stack = IndexedStack(index: _index, children: _pages);
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 840) {
          return Scaffold(
            body: Row(
              children: <Widget>[
                NavigationRail(
                  selectedIndex: _index,
                  onDestinationSelected: onSelected,
                  labelType: NavigationRailLabelType.all,
                  destinations: destinations.map((destination) => NavigationRailDestination(icon: destination.icon, selectedIcon: destination.selectedIcon, label: Text(destination.label))).toList(),
                ),
                const VerticalDivider(width: 1),
                Expanded(child: stack),
              ],
            ),
          );
        }
        return Scaffold(
          body: stack,
          bottomNavigationBar: NavigationBar(selectedIndex: _index, onDestinationSelected: onSelected, destinations: destinations),
        );
      },
    );
  }
}
