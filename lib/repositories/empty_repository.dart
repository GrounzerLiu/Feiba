import '../models.dart';
import 'tieba_repository.dart';

/// 默认空仓库：未登录且未注入数据时使用，不伪造用户、吧与帖子。
/// 种子数据只通过测试或显式注入进入界面。
class EmptyTiebaRepository implements TiebaRepository {
  const EmptyTiebaRepository();

  @override
  List<TiebaUser> users() => const <TiebaUser>[];

  @override
  List<Forum> forums() => const <Forum>[];

  @override
  List<TiebaThread> allThreads() => const <TiebaThread>[];

  @override
  List<TiebaThread> threadsOfForum(String forumId) => const <TiebaThread>[];

  @override
  List<TiebaThread> threadsOfUser(String userId) => const <TiebaThread>[];

  @override
  List<TiebaThread> favoritedThreads() => const <TiebaThread>[];

  @override
  Forum toggleFollowForum(String forumId) => Forum(id: forumId, name: forumId, description: '', memberCount: 0, threadCount: 0, colorSeed: 0);

  @override
  TiebaUser toggleFollowUser(String userId) => TiebaUser(id: userId, name: userId, level: 0, signature: '', colorSeed: 0);

  @override
  TiebaUser renameUser(String userId, String name) => TiebaUser(id: userId, name: name, level: 0, signature: '', colorSeed: 0);

  TiebaThread _dummyThread(String threadId) => TiebaThread(id: threadId, forumId: '', authorId: '', title: '', content: '', createdAt: DateTime.now(), likeCount: 0);

  @override
  TiebaThread toggleLikeThread(String threadId) => _dummyThread(threadId);

  @override
  TiebaThread toggleFavoriteThread(String threadId) => _dummyThread(threadId);

  @override
  TiebaReply toggleLikeReply(String threadId, String replyId) => TiebaReply(id: replyId, authorId: '', content: '', createdAt: DateTime.now(), likeCount: 0);

  @override
  TiebaThread addReply(String threadId, String authorId, String content) => _dummyThread(threadId);

  @override
  TiebaThread createThread(String forumId, String authorId, String title, String content) => TiebaThread(id: '', forumId: forumId, authorId: authorId, title: title, content: content, createdAt: DateTime.now(), likeCount: 0);
}
