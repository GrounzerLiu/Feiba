import 'package:flutter/material.dart';

import '../models.dart';

/// 吧规页：展示本吧简介与规则说明（对照 TiebaLite ForumRuleDetailPage）。
class ForumRulePage extends StatelessWidget {
  const ForumRulePage({super.key, required this.forum});

  final Forum forum;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('吧规')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: <Widget>[
          Text(forum.name, style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          Text(forum.description.isEmpty ? '本吧暂无吧规说明。' : forum.description, style: theme.textTheme.bodyMedium?.copyWith(height: 1.6)),
        ],
      ),
    );
  }
}
