import 'package:flutter/material.dart';

import '../models.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';
import '../widgets/network_image.dart';
import 'reply_page.dart';

/// 楼中楼页：父回复 + 子回复列表（对照 TiebaLite SubPostsPage，远程走 /c/f/pb/floor）。
class SubPostsPage extends StatefulWidget {
  const SubPostsPage({super.key, required this.threadId, required this.reply});

  final String threadId;
  final TiebaReply reply;

  @override
  State<SubPostsPage> createState() => _SubPostsPageState();
}

class _SubPostsPageState extends State<SubPostsPage> {
  late Future<List<TiebaReply>> _future;
  bool _requested = false;

  @override
  void initState() {
    super.initState();
    _future = Future<List<TiebaReply>>.value(widget.reply.subReplies);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_requested) {
      _requested = true;
      final state = FeibaScope.of(context);
      _future = state.fetchSubPosts(widget.threadId, widget.reply.id);
    }
  }

  Widget _images(List<String> images) {
    if (images.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: images.map((url) => ClipRRect(borderRadius: BorderRadius.circular(10), child: FeibaNetworkImage(url: url, width: 150, height: 110))).toList(),
      ),
    );
  }

  Widget _replyTile(BuildContext context, FeibaState state, TiebaReply reply) {
    final author = state.userById(reply.authorId);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          UserAvatar(user: author, radius: 17),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(author.name, style: Theme.of(context).textTheme.titleSmall, maxLines: 1, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 2),
                Text(relativeTime(reply.createdAt), style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant)),
                const SizedBox(height: 4),
                Text(reply.content, style: Theme.of(context).textTheme.bodyMedium?.copyWith(height: 1.45)),
                _images(reply.images),
              ],
            ),
          ),
          IconButton(
            tooltip: '回复',
            icon: const Icon(Icons.reply_outlined),
            onPressed: () {
              Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => ReplyPage(threadId: widget.threadId, replyUserName: author.name, quoteId: reply.id)));
            },
          ),
          LikeButton(liked: reply.liked, count: reply.likeCount, onTap: () => state.toggleLikeReply(widget.threadId, reply.id)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = FeibaScope.of(context);
    final author = state.userById(widget.reply.authorId);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('楼中楼')),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
          child: InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: () async {
              await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => ReplyPage(threadId: widget.threadId)));
              if (mounted) {
                setState(() {
                  _future = state.fetchSubPosts(widget.threadId, widget.reply.id);
                });
              }
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
              decoration: BoxDecoration(border: Border.all(color: theme.colorScheme.outline), borderRadius: BorderRadius.circular(10)),
              child: Row(
                children: <Widget>[
                  Icon(Icons.edit_outlined, size: 18, color: theme.colorScheme.onSurfaceVariant),
                  const SizedBox(width: 8),
                  Text('写下你的回复…', style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                ],
              ),
            ),
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 20),
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    UserAvatar(user: author, radius: 20),
                    const SizedBox(width: 10),
                    Expanded(child: Text(author.name, style: theme.textTheme.titleSmall, maxLines: 1, overflow: TextOverflow.ellipsis)),
                    Text(relativeTime(widget.reply.createdAt), style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                  ],
                ),
                const SizedBox(height: 10),
                Text(widget.reply.content, style: theme.textTheme.bodyMedium?.copyWith(height: 1.5)),
                _images(widget.reply.images),
              ],
            ),
          ),
          const Divider(height: 20),
          Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Text('子回复', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700))),
          const SizedBox(height: 4),
          FutureBuilder<List<TiebaReply>>(
            future: _future,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting && !snapshot.hasData) {
                return const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator()));
              }
              final replies = snapshot.data ?? widget.reply.subReplies;
              if (replies.isEmpty) {
                return const EmptyState(icon: Icons.mode_comment_outlined, message: '暂无子回复');
              }
              return Column(children: replies.map((reply) => _replyTile(context, state, reply)).toList());
            },
          ),
        ],
      ),
    );
  }
}
