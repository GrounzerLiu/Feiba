import 'package:flutter/material.dart';

import '../models.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';
import 'profile_page.dart';

/// 主题页：主帖 + 楼层回复 + 底部回帖框。
class ThreadPage extends StatefulWidget {
  const ThreadPage({super.key, required this.threadId});

  final String threadId;

  @override
  State<ThreadPage> createState() => _ThreadPageState();
}

class _ThreadPageState extends State<ThreadPage> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _send(FeibaState state) {
    final text = _controller.text.trim();
    if (text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('回复内容不能为空')));
      return;
    }
    state.addReply(widget.threadId, text);
    _controller.clear();
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('回复已发布')));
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
        actions: <Widget>[
          FavoriteToggle(favorited: thread.favorited, onTap: () => state.toggleFavoriteThread(thread.id)),
        ],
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
                      const SizedBox(height: 8),
                      Row(
                        children: <Widget>[
                          LikeButton(liked: thread.liked, count: thread.likeCount, onTap: () => state.toggleLikeThread(thread.id)),
                          TextButton.icon(
                            onPressed: () => state.toggleFavoriteThread(thread.id),
                            icon: Icon(thread.favorited ? Icons.bookmark : Icons.bookmark_border),
                            label: Text(thread.favorited ? '已收藏' : '收藏'),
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
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      minLines: 1,
                      maxLines: 4,
                      decoration: const InputDecoration(
                        hintText: '写下你的回复…',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      onSubmitted: (_) => _send(state),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(onPressed: () => _send(state), child: const Text('发送')),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _replyRows(BuildContext context, FeibaState state, TiebaThread thread) {
    final theme = Theme.of(context);
    final rows = <Widget>[];
    for (var i = 0; i < thread.replies.length; i++) {
      final reply = thread.replies[i];
      final replyAuthor = state.userById(reply.authorId);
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
                    Text(reply.content, style: theme.textTheme.bodyMedium?.copyWith(height: 1.45)),
                  ],
                ),
              ),
              LikeButton(liked: reply.liked, count: reply.likeCount, onTap: () => state.toggleLikeReply(thread.id, reply.id)),
            ],
          ),
        ),
      );
    }
    return rows;
  }
}
