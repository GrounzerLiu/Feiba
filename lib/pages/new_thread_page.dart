import 'package:flutter/material.dart';

import '../state/app_state.dart';

/// 发主题帖：选择吧、填标题与内容，发布后回到上一页并出现在对应吧与首页流顶部。
class NewThreadPage extends StatefulWidget {
  const NewThreadPage({super.key, this.forumId});

  final String? forumId;

  @override
  State<NewThreadPage> createState() => _NewThreadPageState();
}

class _NewThreadPageState extends State<NewThreadPage> {
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _contentController = TextEditingController();
  String? _selectedForumId;

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  void _publish(FeibaState state, String forumId) {
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final title = _titleController.text.trim();
    final content = _contentController.text.trim();
    if (title.isEmpty || content.isEmpty) {
      messenger.showSnackBar(const SnackBar(content: Text('标题和内容都要填写')));
      return;
    }
    state.createThread(forumId: forumId, title: title, content: content);
    navigator.pop();
    messenger.showSnackBar(const SnackBar(content: Text('主题帖已发布')));
  }

  @override
  Widget build(BuildContext context) {
    final state = FeibaScope.of(context);
    final theme = Theme.of(context);
    final selectedForumId = _selectedForumId ?? widget.forumId ?? (state.followedForums.isNotEmpty ? state.followedForums.first.id : state.forums.first.id);
    return Scaffold(
      appBar: AppBar(title: const Text('发主题帖')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: <Widget>[
          Text('选择吧', style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: state.forums.map((forum) {
              return ChoiceChip(
                label: Text(forum.name),
                selected: forum.id == selectedForumId,
                onSelected: (_) => setState(() => _selectedForumId = forum.id),
              );
            }).toList(),
          ),
          const SizedBox(height: 20),
          TextField(
            controller: _titleController,
            decoration: const InputDecoration(labelText: '标题', hintText: '一句话说清主题', border: OutlineInputBorder()),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _contentController,
            minLines: 5,
            maxLines: 8,
            decoration: const InputDecoration(labelText: '内容', hintText: '详细说说你的想法、经验或问题…', border: OutlineInputBorder(), alignLabelWithHint: true),
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: () => _publish(state, selectedForumId),
            icon: const Icon(Icons.send),
            label: const Text('发布主题帖'),
          ),
        ],
      ),
    );
  }
}
