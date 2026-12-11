import 'package:flutter/material.dart';

import '../models.dart';
import '../repositories/tieba_repository.dart';
import '../theme.dart';

/// 应用级状态：持有数据快照、主题设置与当前用户，所有变更动作都走仓库层，
/// 然后刷新快照并通知界面。用 ChangeNotifier 实现，不引入额外状态库依赖。
class FeibaState extends ChangeNotifier {
  FeibaState(this.repository) {
    _reload();
  }

  final TiebaRepository repository;

  ThemeMode themeMode = ThemeMode.system;
  Color seedColor = feibaSeedColors.first;
  double textScale = 1.0;
  String currentUserId = 'u_me';

  List<String> searchHistory = <String>['Flutter', '贴吧', '摄影'];
  List<TiebaUser> users = <TiebaUser>[];
  List<Forum> forums = <Forum>[];
  List<TiebaThread> threads = <TiebaThread>[];

  void _reload() {
    users = repository.users();
    forums = repository.forums();
    threads = repository.allThreads();
  }

  void reload() {
    _reload();
    notifyListeners();
  }

  TiebaUser get currentUser => userById(currentUserId);

  TiebaUser userById(String userId) {
    return users.firstWhere((user) => user.id == userId, orElse: () => users.first);
  }

  Forum forumById(String forumId) {
    return forums.firstWhere((forum) => forum.id == forumId, orElse: () => forums.first);
  }

  TiebaThread threadById(String threadId) {
    return threads.firstWhere((thread) => thread.id == threadId, orElse: () => threads.first);
  }

  List<Forum> get followedForums => forums.where((forum) => forum.isFollowing).toList();

  List<TiebaThread> get favoriteThreads {
    return threads.where((thread) => thread.favorited).toList();
  }

  List<TiebaThread> threadsOfForum(String forumId) {
    return threads.where((thread) => thread.forumId == forumId).toList();
  }

  List<TiebaThread> threadsOfUser(String userId) {
    return threads.where((thread) => thread.authorId == userId).toList();
  }

  void _mutate(void Function() action) {
    action();
    _reload();
    notifyListeners();
  }

  void toggleFollowForum(String forumId) {
    _mutate(() => repository.toggleFollowForum(forumId));
  }

  void toggleFollowUser(String userId) {
    _mutate(() => repository.toggleFollowUser(userId));
  }

  void toggleLikeThread(String threadId) {
    _mutate(() => repository.toggleLikeThread(threadId));
  }

  void toggleFavoriteThread(String threadId) {
    _mutate(() => repository.toggleFavoriteThread(threadId));
  }

  void toggleLikeReply(String threadId, String replyId) {
    _mutate(() => repository.toggleLikeReply(threadId, replyId));
  }

  void addReply(String threadId, String content) {
    _mutate(() => repository.addReply(threadId, currentUserId, content));
  }

  void createThread({required String forumId, required String title, required String content}) {
    _mutate(() => repository.createThread(forumId, currentUserId, title, content));
  }

  void renameCurrentUser(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    _mutate(() => repository.renameUser(currentUserId, trimmed));
  }

  void setThemeMode(ThemeMode mode) {
    themeMode = mode;
    notifyListeners();
  }

  void setSeedColor(Color color) {
    seedColor = color;
    notifyListeners();
  }

  void setTextScale(double value) {
    textScale = value;
    notifyListeners();
  }

  void addSearchHistory(String query) {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return;
    searchHistory = <String>[
      trimmed,
      ...searchHistory.where((item) => item != trimmed),
    ].take(8).toList();
    notifyListeners();
  }

  List<TiebaThread> searchThreads(String query) {
    final keyword = query.trim().toLowerCase();
    if (keyword.isEmpty) return threads;
    return threads.where((thread) {
      return thread.title.toLowerCase().contains(keyword) ||
          thread.content.toLowerCase().contains(keyword) ||
          thread.replies.any((reply) => reply.content.toLowerCase().contains(keyword));
    }).toList();
  }

  List<Forum> searchForums(String query) {
    final keyword = query.trim().toLowerCase();
    if (keyword.isEmpty) return forums;
    return forums.where((forum) {
      return forum.name.toLowerCase().contains(keyword) ||
          forum.description.toLowerCase().contains(keyword);
    }).toList();
  }

  List<TiebaUser> searchUsers(String query) {
    final keyword = query.trim().toLowerCase();
    if (keyword.isEmpty) return users;
    return users.where((user) => user.name.toLowerCase().contains(keyword)).toList();
  }
}

/// 把 FeibaState 注入子树。页面里用 FeibaScope.of(context) 取状态，
/// 并自动订阅变化重建。
class FeibaScope extends InheritedNotifier<FeibaState> {
  const FeibaScope({super.key, required FeibaState notifier, required super.child})
      : super(notifier: notifier);

  static FeibaState of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<FeibaScope>();
    assert(scope != null, 'FeibaScope not found in widget tree');
    return scope!.notifier!;
  }
}
