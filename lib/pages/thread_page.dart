import 'dart:async';
import 'package:flutter/services.dart';

import 'package:flutter/material.dart';

import '../models.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';
import '../widgets/network_image.dart';
import 'profile_page.dart';
import 'photo_view_page.dart';
import 'reply_page.dart';
import 'subposts_page.dart';

/// 主题页：主帖 + 楼层回复 + 底部回帖框。
class ThreadPage extends StatefulWidget {
  const ThreadPage({super.key, required this.threadId});

  final String threadId;

  @override
  State<ThreadPage> createState() => _ThreadPageState();
}

class _ThreadPageState extends State<ThreadPage> {
  bool _seeLz = false;
  bool _immersive = false;
  bool _desc = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final state = FeibaScope.of(context);
      state.recordHistory(widget.threadId);
      unawaited(state.refreshThread(widget.threadId));
    });
  }

  void _showThreadMenu(BuildContext context, FeibaState state, TiebaThread thread) {
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(12))),
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: <Widget>[
            Container(
              margin: const EdgeInsets.only(top: 12, bottom: 16),
              width: MediaQuery.sizeOf(context).width * 0.25,
              height: 4,
              decoration: BoxDecoration(color: Theme.of(context).colorScheme.surfaceContainerHighest, borderRadius: BorderRadius.circular(100)),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 16,
                crossAxisSpacing: 16,
                childAspectRatio: 3.2,
                children: <Widget>[
                  _menuToggle(
                    context,
                    checked: _seeLz,
                    icon: Icon(_seeLz ? Icons.face : Icons.face_retouching_off),
                    label: '只看楼主',
                    onTap: () {
                      setState(() => _seeLz = !_seeLz);
                      Navigator.of(context).pop();
                      unawaited(state.refreshThread(thread.id, seeLz: _seeLz, desc: _desc));
                    },
                  ),
                  if (state.loggedIn)
                    _menuToggle(
                      context,
                      checked: thread.favorited,
                      icon: Icon(thread.favorited ? Icons.star : Icons.star_border),
                      label: thread.favorited ? '已收藏' : '收藏',
                      onTap: () {
                        Navigator.of(context).pop();
                        state.toggleFavoriteThread(thread.id);
                      },
                    ),
                  _menuToggle(
                    context,
                    checked: _immersive,
                    icon: Icon(_immersive ? Icons.smartphone : Icons.smartphone_outlined),
                    label: '沉浸模式',
                    onTap: () {
                      setState(() => _immersive = !_immersive);
                      Navigator.of(context).pop();
                    },
                  ),
                  _menuToggle(
                    context,
                    checked: _desc,
                    icon: const Icon(Icons.swap_vert),
                    label: _desc ? '按楼层倒序' : '按楼层正序',
                    onTap: () {
                      setState(() => _desc = !_desc);
                      Navigator.of(context).pop();
                      unawaited(state.refreshThread(thread.id, seeLz: _seeLz, desc: _desc));
                    },
                  ),
                  _menuToggle(
                    context,
                    checked: false,
                    icon: const Icon(Icons.launch),
                    label: '跳转到页',
                    onTap: () {
                      Navigator.of(context).pop();
                      _showJumpPageDialog(context, state, thread);
                    },
                  ),
                  _menuToggle(
                    context,
                    checked: false,
                    icon: const Icon(Icons.share_outlined),
                    label: '分享',
                    onTap: () async {
                      Navigator.of(context).pop();
                      await Clipboard.setData(ClipboardData(text: 'https://tieba.baidu.com/p/${thread.id}'));
                      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('链接已复制')));
                    },
                  ),
                  _menuToggle(
                    context,
                    checked: false,
                    icon: const Icon(Icons.link),
                    label: '复制链接',
                    onTap: () async {
                      Navigator.of(context).pop();
                      await Clipboard.setData(ClipboardData(text: 'https://tieba.baidu.com/p/${thread.id}'));
                      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('链接已复制')));
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Widget _menuToggle(BuildContext context, {required bool checked, required Widget icon, required String label, required VoidCallback onTap}) {
    final theme = Theme.of(context);
    final text = label.length < 4 ? label.padRight(4) : label;
    return InkWell(
      borderRadius: BorderRadius.circular(6),
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(color: checked ? theme.colorScheme.primary : theme.colorScheme.surfaceContainerHighest, borderRadius: BorderRadius.circular(6)),
        child: Center(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              IconTheme.merge(data: IconThemeData(color: checked ? theme.colorScheme.onPrimary : theme.colorScheme.onSurface), child: icon),
              const SizedBox(width: 16),
              Text(text, textAlign: TextAlign.center, style: TextStyle(fontSize: 14, color: checked ? theme.colorScheme.onPrimary : theme.colorScheme.onSurface)),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showJumpPageDialog(BuildContext context, FeibaState state, TiebaThread thread) async {
    final controller = TextEditingController();
    final value = await showDialog<int>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('跳页'),
        content: TextField(controller: controller, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: '页码')),
        actions: <Widget>[
          TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('取消')),
          FilledButton(onPressed: () => Navigator.of(context).pop(int.tryParse(controller.text.trim()) ?? 1), child: const Text('跳转')),
        ],
      ),
    );
    controller.dispose();
    if (value == null || value < 1 || !context.mounted) return;
    await state.jumpThreadPage(thread.id, value, seeLz: _seeLz, desc: _desc);
  }

  void _showReplyMenu(BuildContext context, FeibaState state, TiebaThread thread, TiebaReply reply) {
    showModalBottomSheet<void>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            ListTile(
              leading: const Icon(Icons.copy_outlined),
              title: const Text('复制'),
              onTap: () async {
                Navigator.of(context).pop();
                await Clipboard.setData(ClipboardData(text: reply.content));
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('已复制')));
                }
              },
            ),
            ListTile(
              leading: const Icon(Icons.reply_outlined),
              title: const Text('回复'),
              onTap: () async {
                Navigator.of(context).pop();
                await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => ReplyPage(threadId: thread.id, quoteId: reply.id)));
                if (context.mounted) unawaited(state.refreshThread(thread.id, seeLz: _seeLz, desc: _desc));
              },
            ),
          ],
        ),
      ),
    );
  }

  void _openAuthor(BuildContext context, String userId) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => UserProfilePage(userId: userId)));
  }

  @override
  Widget build(BuildContext context) {
    final state = FeibaScope.of(context);
    final thread = state.threadById(widget.threadId);
    final author = state.userById(thread.authorId);
    final forum = state.forumById(thread.forumId);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(forum.name),
      ),
      body: Column(
        children: <Widget>[
          Expanded(
            child: ListView(
              padding: const EdgeInsets.only(bottom: 16),
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      if (!_immersive)
                        Row(
                          children: <Widget>[
                            GestureDetector(onTap: () => _openAuthor(context, author.id), child: UserAvatar(user: author, radius: 22)),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Row(
                                  children: <Widget>[
                                    Flexible(child: GestureDetector(onTap: () => _openAuthor(context, author.id), child: Text(author.name, style: theme.textTheme.titleSmall, maxLines: 1, overflow: TextOverflow.ellipsis))),
                                    const SizedBox(width: 8),
                                    LevelBadge(level: author.level),
                                  ],
                                ),
                                Text('${relativeTime(thread.createdAt)} · 来自 ${forum.name}', style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Text(thread.title, style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
                      const SizedBox(height: 10),
                      Text(thread.content, style: theme.textTheme.bodyLarge?.copyWith(height: 1.55)),
                      if (thread.images.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 10),
                          child: Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: thread.images.asMap().entries.map((entry) => GestureDetector(onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => PhotoViewPage(images: thread.images, initialIndex: entry.key))), child: ClipRRect(borderRadius: BorderRadius.circular(10), child: FeibaNetworkImage(url: entry.value, width: 160, height: 120)))).toList(),
                          ),
                        ),
                      const SizedBox(height: 8),
                      Row(
                        children: <Widget>[
                          TextButton.icon(
                            onPressed: () => state.toggleLikeThread(thread.id),
                            style: TextButton.styleFrom(foregroundColor: thread.liked ? theme.colorScheme.primary : theme.colorScheme.onSurfaceVariant, padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4)),
                            icon: Icon(thread.liked ? Icons.favorite : Icons.favorite_border, size: 16),
                            label: Text(thread.likeCount > 0 ? formatCount(thread.likeCount) : '', style: const TextStyle(fontSize: 12)),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const Divider(height: 24),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Text('共 ${thread.replyCount} 条回复', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                ),
                const SizedBox(height: 8),
                if (thread.replies.isEmpty)
                  const EmptyState(icon: Icons.chat_bubble_outline, message: '还没有回复，来说两句吧')
                else
                  ..._replyRows(context, state, thread),
                if (state.remoteMode && thread.replies.isNotEmpty)
                  Center(child: TextButton(onPressed: () => state.loadMoreReplies(thread.id), child: const Text('加载更多回复'))),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(6),
                      onTap: () async {
                        await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => ReplyPage(threadId: thread.id)));
                        if (mounted) unawaited(state.refreshThread(thread.id, seeLz: _seeLz, desc: _desc));
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                        decoration: BoxDecoration(color: theme.colorScheme.surfaceContainerHighest, borderRadius: BorderRadius.circular(6)),
                        child: Text('评论一番', style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  TextButton.icon(
                    onPressed: () => state.toggleLikeThread(thread.id),
                    style: TextButton.styleFrom(foregroundColor: thread.liked ? theme.colorScheme.primary : theme.colorScheme.onSurfaceVariant, padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8)),
                    icon: Icon(thread.liked ? Icons.favorite : Icons.favorite_border),
                    label: Text(thread.likeCount > 0 ? formatCount(thread.likeCount) : '', style: const TextStyle(fontSize: 12)),
                  ),
                  IconButton(tooltip: '更多', icon: const Icon(Icons.more_vert), onPressed: () => _showThreadMenu(context, state, thread)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _openSubPosts(BuildContext context, TiebaThread thread, TiebaReply reply) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => SubPostsPage(threadId: thread.id, reply: reply)));
  }

  List<Widget> _replyRows(BuildContext context, FeibaState state, TiebaThread thread) {
    final theme = Theme.of(context);
    final rows = <Widget>[];
    final visibleReplies = state.hideBlockedContent ? thread.replies.where((reply) => !state.isBlocked(reply.authorId)).toList() : thread.replies;
    for (var i = 0; i < visibleReplies.length; i++) {
      final reply = visibleReplies[i];
      final replyAuthor = state.userById(reply.authorId);
      if (_immersive) {
        rows.add(
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(reply.content, style: theme.textTheme.bodyMedium?.copyWith(height: 1.5)),
              ],
            ),
          ),
        );
        continue;
      }
      rows.add(
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              GestureDetector(onTap: () => _openAuthor(context, replyAuthor.id), child: UserAvatar(user: replyAuthor, radius: 17)),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Flexible(child: Text(replyAuthor.name, style: theme.textTheme.titleSmall, maxLines: 1, overflow: TextOverflow.ellipsis)),
                        const SizedBox(width: 6),
                        Text('#${i + 2}', style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                        const SizedBox(width: 6),
                        Text(relativeTime(reply.createdAt), style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                      ],
                    ),
                    const SizedBox(height: 4),
                    GestureDetector(
                      onTap: () => _openSubPosts(context, thread, reply),
                      onLongPress: () => _showReplyMenu(context, state, thread, reply),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(reply.content, style: theme.textTheme.bodyMedium?.copyWith(height: 1.45)),
                          if (reply.images.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: reply.images.asMap().entries.map((entry) => GestureDetector(onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => PhotoViewPage(images: reply.images, initialIndex: entry.key))), child: ClipRRect(borderRadius: BorderRadius.circular(10), child: FeibaNetworkImage(url: entry.value, width: 140, height: 100)))).toList(),
                              ),
                            ),
                          Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(reply.subReplies.isNotEmpty ? '共 ${reply.subReplies.length} 条子回复，点击查看' : '点击查看子回复', style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.primary)),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              TextButton.icon(
                onPressed: () => state.toggleLikeReply(thread.id, reply.id),
                style: TextButton.styleFrom(foregroundColor: reply.liked ? theme.colorScheme.primary : theme.colorScheme.onSurfaceVariant, padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4)),
                icon: Icon(reply.liked ? Icons.favorite : Icons.favorite_border, size: 16),
                label: Text(reply.likeCount > 0 ? formatCount(reply.likeCount) : '', style: const TextStyle(fontSize: 12)),
              ),
            ],
          ),
        ),
      );
    }
    return rows;
  }
}
