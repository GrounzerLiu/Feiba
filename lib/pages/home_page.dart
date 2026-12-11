import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';
import '../widgets/network_image.dart';
import 'account_login.dart';
import 'forums_page.dart';
import 'search_page.dart';
import 'sign_page.dart';

/// 首页：搜索框、历史吧横条、置顶吧区与全部吧网格（对照 TiebaLite HomePage）。
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  bool _listSingle = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final state = FeibaScope.of(context);
      if (state.loggedIn) unawaited(state.refreshHomeForums());
    });
  }
  bool _expandHistory = true;

  Widget _headerChip(String text, {bool invert = false}) {
    final theme = Theme.of(context);
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(left: 16),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: invert ? theme.colorScheme.primary : theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(100),
      ),
        child: Text(
          text,
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: invert ? theme.colorScheme.onPrimary : theme.colorScheme.onSurfaceVariant),
        ),
      ),
    );
  }

  Widget _forumAvatar(Forum forum, double size) {
    final initial = CircleAvatar(
      radius: size / 2,
      backgroundColor: Color(forum.colorSeed),
      child: Text(
        forum.name.isEmpty ? '?' : forum.name.substring(0, 1),
        style: TextStyle(color: Colors.white, fontSize: size * 0.45, fontWeight: FontWeight.w600),
      ),
    );
    if (forum.avatarUrl == null || forum.avatarUrl!.isEmpty) return initial;
    return ClipOval(
      child: SizedBox(
        width: size,
        height: size,
        child: FeibaNetworkImage(url: forum.avatarUrl!, width: size, height: size, fallback: initial),
      ),
    );
  }

  Future<void> _confirmUnfollow(BuildContext context, FeibaState state, Forum forum) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        content: Text('确定取消关注“${forum.name}”吗？'),
        actions: <Widget>[
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('取消')),
          FilledButton(onPressed: () => Navigator.of(context).pop(true), child: const Text('取关')),
        ],
      ),
    );
    if (confirmed == true) state.toggleFollowForum(forum.id);
  }

  void _showForumMenu(BuildContext context, FeibaState state, Forum forum, bool isTop) {
    showModalBottomSheet<void>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            ListTile(
              leading: const Icon(Icons.push_pin_outlined),
              title: Text(isTop ? '取消置顶' : '置顶'),
              onTap: () {
                Navigator.of(context).pop();
                state.toggleTopForum(forum.id);
              },
            ),
            ListTile(
              leading: const Icon(Icons.copy_outlined),
              title: const Text('复制吧名'),
              onTap: () async {
                Navigator.of(context).pop();
                await Clipboard.setData(ClipboardData(text: forum.name));
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('吧名已复制')));
                }
              },
            ),
            ListTile(
              leading: const Icon(Icons.remove_circle_outline),
              title: const Text('取关'),
              onTap: () {
                Navigator.of(context).pop();
                _confirmUnfollow(this.context, state, forum);
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _forumItem(BuildContext context, FeibaState state, Forum forum, bool isTop, {bool showAvatar = true}) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => ForumDetailPage(forumId: forum.id))),
      onLongPress: () => _showForumMenu(context, state, forum, isTop),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: <Widget>[
            if (showAvatar) ...<Widget>[_forumAvatar(forum, 40), const SizedBox(width: 14)],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  Text(forum.name, maxLines: 1, softWrap: false, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                  if (showAvatar) ...<Widget>[
                    const SizedBox(height: 2),
                    Text(
                      '热度 ${formatCount(forum.hotNum)}',
                      softWrap: false,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: theme.colorScheme.onSurfaceVariant, fontSize: 10),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              width: 54,
              padding: const EdgeInsets.symmetric(vertical: 4),
              decoration: BoxDecoration(color: theme.colorScheme.surfaceContainerHighest, borderRadius: BorderRadius.circular(3)),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  Text('Lv.${forum.levelId}', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                  if (forum.isSigned) ...<Widget>[
                    const SizedBox(width: 4),
                    Icon(Icons.check, size: 12, color: theme.colorScheme.onSurfaceVariant),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
        ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = FeibaScope.of(context);
    final theme = Theme.of(context);
    final followed = state.followedForums;
    final topForums = followed.where((forum) => state.isTopForum(forum.id)).toList();
    final regularForums = followed.where((forum) => !state.isTopForum(forum.id)).toList();
    final historyForums = state.forums.where((forum) => state.historyForumIds.contains(forum.id)).toList();
    final showHistory = historyForums.isNotEmpty;
    return Scaffold(
      appBar: AppBar(
        title: const Text('首页', style: TextStyle(fontWeight: FontWeight.w800)),
        actions: <Widget>[
          IconButton(
            tooltip: '一键签到',
            icon: const Icon(Icons.fact_check_outlined),
            onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const SignPage())),
          ),
          IconButton(
            tooltip: '切换单列/双列',
            icon: const Icon(Icons.view_agenda_outlined),
            onPressed: () => setState(() => _listSingle = !_listSingle),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          if (state.loggedIn) {
            await state.refreshHomeForums();
          } else if (state.remoteMode) {
            await state.refreshRemoteFeed();
          } else {
            await Future<void>.delayed(const Duration(milliseconds: 600));
            state.reload();
          }
        },
        child: ListView(
          padding: const EdgeInsets.only(bottom: 12),
          children: <Widget>[
            if (state.loadingRemote) const LinearProgressIndicator(),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: InkWell(
                borderRadius: BorderRadius.circular(6),
                onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const SearchPage())),
                child: Container(
                  height: 44,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(color: theme.colorScheme.surfaceContainerHighest, borderRadius: BorderRadius.circular(6)),
                  child: Row(
                    children: <Widget>[
                      Icon(Icons.search, color: theme.colorScheme.onSurfaceVariant),
                      const SizedBox(width: 12),
                      Text('搜索吧、主题帖和用户', style: TextStyle(color: theme.colorScheme.onSurfaceVariant)),
                    ],
                  ),
                ),
              ),
            ),
            if (!state.loggedIn && followed.isEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    const Text('登录后将显示你关注的吧', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: () => showAccountLoginOptions(context, state),
                      icon: const Icon(Icons.login),
                      label: const Text('去登录'),
                    ),
                  ],
                ),
              ),
            if (showHistory) ...<Widget>[
              InkWell(
                onTap: () => setState(() => _expandHistory = !_expandHistory),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    children: <Widget>[
                      _headerChip('历史吧'),
                      const Spacer(),
                      AnimatedRotation(turns: _expandHistory ? 0.25 : 0, duration: const Duration(milliseconds: 200), child: const Icon(Icons.keyboard_arrow_right, size: 24)),
                      const SizedBox(width: 16),
                    ],
                  ),
                ),
              ),
              if (_expandHistory)
                SizedBox(
                  height: 40,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    itemCount: historyForums.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (context, index) {
                      final forum = historyForums[index];
                      return InkWell(
                        borderRadius: BorderRadius.circular(100),
                        onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => ForumDetailPage(forumId: forum.id))),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                          decoration: BoxDecoration(color: theme.colorScheme.surfaceContainerHighest, borderRadius: BorderRadius.circular(100)),
                          child: Row(
                            children: <Widget>[
                              _forumAvatar(forum, 24),
                              const SizedBox(width: 4),
                              Padding(padding: const EdgeInsets.only(right: 4), child: Text(forum.name, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold))),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
            ],
            if (topForums.isNotEmpty) ...<Widget>[
              Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: _headerChip('置顶的吧', invert: true)),
              if (_listSingle)
                Column(children: topForums.map((forum) => _forumItem(context, state, forum, true, showAvatar: true)).toList())
              else
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent: 180, mainAxisExtent: 64),
                  itemCount: topForums.length,
                  itemBuilder: (context, index) => _forumItem(context, state, topForums[index], true, showAvatar: false),
                ),
            ],
            if (showHistory || topForums.isNotEmpty) Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: _headerChip('全部的吧')),
            if (followed.isEmpty && state.loggedIn)
              const Padding(padding: EdgeInsets.fromLTRB(16, 24, 16, 8), child: EmptyState(icon: Icons.forum_outlined, message: '还没关注任何吧，去「动态」页面逛逛再关注几个'))
            else if (_listSingle)
              Column(children: regularForums.map((forum) => _forumItem(context, state, forum, false, showAvatar: true)).toList())
            else
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                padding: EdgeInsets.zero,
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent: 180, mainAxisExtent: 64),
                itemCount: regularForums.length,
                itemBuilder: (context, index) => _forumItem(context, state, regularForums[index], false, showAvatar: false),
              ),
          ],
        ),
      ),
    );
  }
}
