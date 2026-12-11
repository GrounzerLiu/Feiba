import 'package:flutter/material.dart';

import '../state/app_state.dart';

/// 回帖编辑页：底部回帖栏与楼中楼引用回复共用（对照 TiebaLite ReplyPage）。
class ReplyPage extends StatefulWidget {
  const ReplyPage({super.key, required this.threadId, this.replyUserName, this.quoteId = ''});

  final String threadId;
  final String? replyUserName;
  final String quoteId;

  @override
  State<ReplyPage> createState() => _ReplyPageState();
}

class _ReplyPageState extends State<ReplyPage> {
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
    state.addReply(widget.threadId, text, quoteId: widget.quoteId);
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('回复已发布')));
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final state = FeibaScope.of(context);
    final theme = Theme.of(context);
    final replyName = widget.replyUserName;
    return Scaffold(
      appBar: AppBar(title: const Text('回复')),
      body: Column(
        children: <Widget>[
          if (replyName != null && replyName.isNotEmpty)
            Container(
              margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(color: theme.colorScheme.surfaceContainerHighest, borderRadius: BorderRadius.circular(8)),
              child: Text('回复 $replyName', style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
            ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              child: TextField(
                controller: _controller,
                autofocus: true,
                maxLines: null,
                expands: true,
                textAlignVertical: TextAlignVertical.top,
                decoration: InputDecoration(
                  hintText: replyName == null || replyName.isEmpty ? '写下你的回复…' : '回复 $replyName',
                  border: const OutlineInputBorder(),
                ),
              ),
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: Row(
                children: <Widget>[
                  const Spacer(),
                  FilledButton(onPressed: () => _send(state), child: const Text('发送')),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
