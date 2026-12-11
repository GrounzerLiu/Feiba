import 'dart:async';

import 'package:flutter/material.dart';

import '../models.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';
import 'profile_page.dart';

/// 关注列表：全部/互相关注筛选与分页加载（对照 TiebaLite FollowListPage）。
class FollowListPage extends StatefulWidget {
  const FollowListPage({super.key, this.title = '关注列表', this.uid = ''});

  final String title;
  final String uid;

  @override
  State<FollowListPage> createState() => _FollowListPageState();
}

class _FollowListPageState extends State<FollowListPage> {
  final List<TiebaUser> _users = <TiebaUser>[];
  int _page = 1;
  int _total = 0;
  String _tips = '';
  bool _loading = true;
  bool _loadingMore = false;
  bool _mutual = false;
  final Set<String> _unfollowedIds = <String>{};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_load(1));
    });
  }

  Future<void> _load(int page) async {
    final state = FeibaScope.of(context);
    setState(() {
      if (page == 1) {
        _loading = true;
      } else {
        _loadingMore = true;
      }
    });
    try {
      final result = await state.fetchFollowList(widget.uid, page);
      if (!mounted) return;
      setState(() {
        if (page == 1) _users.clear();
        _users.addAll(result.users);
        _total = result.total;
        _tips = result.tips;
        _page = page;
        _loading = false;
        _loadingMore = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadingMore = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = FeibaScope.of(context);
    final theme = Theme.of(context);
    final showActions = widget.uid.isEmpty || widget.uid == state.currentUserId;
    final displayUsers = _mutual ? _users.where((user) => user.hasConcerned == 2).toList() : _users;
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : displayUsers.isEmpty
              ? const EmptyState(icon: Icons.person_add_outlined, message: '暂无关注的用户')
              : RefreshIndicator(
                  onRefresh: () => _load(1),
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.only(bottom: 24),
                    children: <Widget>[
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                        child: Row(
                          children: <Widget>[
                            Expanded(child: Text('共 $_total 个关注', style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant))),
                            if (showActions)
                              PopupMenuButton<bool>(
                                tooltip: '筛选',
                                initialValue: _mutual,
                                onSelected: (value) => setState(() => _mutual = value),
                                itemBuilder: (context) => const <PopupMenuEntry<bool>>[
                                  PopupMenuItem<bool>(value: false, child: Text('全部')),
                                  PopupMenuItem<bool>(value: true, child: Text('互相关注')),
                                ],
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                  decoration: BoxDecoration(color: theme.colorScheme.surfaceContainerHighest, borderRadius: BorderRadius.circular(50)),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: <Widget>[
                                      Text(_mutual ? '互相关注' : '全部', style: const TextStyle(fontSize: 13)),
                                      const SizedBox(width: 2),
                                      const Icon(Icons.arrow_drop_down, size: 18),
                                    ],
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      if (_tips.isNotEmpty)
                        Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 8), child: Text(_tips, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant))),
                      ...displayUsers.map((user) => ListTile(
                        leading: UserAvatar(user: user),
                        title: Text(user.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                        subtitle: Text(user.signature, maxLines: 1, overflow: TextOverflow.ellipsis),
                        trailing: showActions && user.id != state.currentUserId
                            ? (_unfollowedIds.contains(user.id)
                                ? const Text('已取关', style: TextStyle(color: Colors.grey))
                                : TextButton(
                                    onPressed: () {
                                      setState(() => _unfollowedIds.add(user.id));
                                      state.toggleFollowUser(user.id);
                                    },
                                    child: const Text('取消关注'),
                                  ))
                            : null,
                        onTap: () {
                          Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => UserProfilePage(userId: user.id)));
                        },
                      )),
                      if (_total == 0 || _users.length < _total)
                        Center(
                          child: TextButton(
                            onPressed: _loadingMore ? null : () => _load(_page + 1),
                            child: Text(_loadingMore ? '加载中…' : '加载更多'),
                          ),
                        ),
                    ],
                  ),
                ),
    );
  }
}
