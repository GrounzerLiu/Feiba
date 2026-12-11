import '../data/seed_data.dart';
import '../models.dart';

// 数据仓库抽象：界面和状态层只依赖这个接口。
// 当前实现是本地种子数据（SeedTiebaRepository），后续接真实贴吧接口时，
// 只需要新增一个实现类替换注入，页面代码不用动。真实接口还需要处理签名、
// Cookie 与 protobuf 等贴吧特有协议，这是单独的一层工作，不在本版范围内。

abstract class TiebaRepository {
  List<TiebaUser> users();
  List<Forum> forums();
  List<TiebaThread> allThreads();
  List<TiebaThread> threadsOfForum(String forumId);
  List<TiebaThread> threadsOfUser(String userId);
  List<TiebaThread> favoritedThreads();

  Forum toggleFollowForum(String forumId);
  TiebaUser toggleFollowUser(String userId);
  TiebaUser renameUser(String userId, String name);
  TiebaThread toggleLikeThread(String threadId);
  TiebaThread toggleFavoriteThread(String threadId);
  TiebaReply toggleLikeReply(String threadId, String replyId);
  TiebaThread addReply(String threadId, String authorId, String content);
  TiebaThread createThread(String forumId, String authorId, String title, String content);
}

/// 基于种子数据的内存实现。所有变更都返回更新后的模型副本，
/// 状态层拿到后刷新本地快照并通知界面。
class SeedTiebaRepository implements TiebaRepository {
  SeedTiebaRepository({
    List<TiebaUser>? users,
    List<Forum>? forums,
    List<TiebaThread>? threads,
  })  : _users = users ?? seedUsers(),
        _forums = forums ?? seedForums(),
        _threads = threads ?? seedThreads();

  final List<TiebaUser> _users;
  final List<Forum> _forums;
  final List<TiebaThread> _threads;
  int _counter = 1000;

  String _newId(String prefix) {
    final id = '$prefix$_counter';
    _counter++;
    return id;
  }

  List<TiebaThread> _sorted(Iterable<TiebaThread> source) {
    final list = List<TiebaThread>.of(source);
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  int _threadIndex(String threadId) {
    final index = _threads.indexWhere((thread) => thread.id == threadId);
    if (index < 0) throw StateError('thread not found: $threadId');
    return index;
  }

  @override
  List<TiebaUser> users() => List<TiebaUser>.of(_users);

  @override
  List<Forum> forums() => List<Forum>.of(_forums);

  @override
  List<TiebaThread> allThreads() => _sorted(_threads);

  @override
  List<TiebaThread> threadsOfForum(String forumId) {
    return _sorted(_threads.where((thread) => thread.forumId == forumId));
  }

  @override
  List<TiebaThread> threadsOfUser(String userId) {
    return _sorted(_threads.where((thread) => thread.authorId == userId));
  }

  @override
  List<TiebaThread> favoritedThreads() {
    return _sorted(_threads.where((thread) => thread.favorited));
  }

  @override
  Forum toggleFollowForum(String forumId) {
    final index = _forums.indexWhere((forum) => forum.id == forumId);
    if (index < 0) throw StateError('forum not found: $forumId');
    final forum = _forums[index];
    final following = !forum.isFollowing;
    final updated = forum.copyWith(
      isFollowing: following,
      memberCount: forum.memberCount + (following ? 1 : -1),
    );
    _forums[index] = updated;
    return updated;
  }

  @override
  TiebaUser toggleFollowUser(String userId) {
    final index = _users.indexWhere((user) => user.id == userId);
    if (index < 0) throw StateError('user not found: $userId');
    final updated = _users[index].copyWith(isFollowing: !_users[index].isFollowing);
    _users[index] = updated;
    return updated;
  }

  @override
  TiebaUser renameUser(String userId, String name) {
    final index = _users.indexWhere((user) => user.id == userId);
    if (index < 0) throw StateError('user not found: $userId');
    final updated = _users[index].copyWith(name: name);
    _users[index] = updated;
    return updated;
  }

  @override
  TiebaThread toggleLikeThread(String threadId) {
    final index = _threadIndex(threadId);
    final thread = _threads[index];
    final liked = !thread.liked;
    final updated = thread.copyWith(
      liked: liked,
      likeCount: (thread.likeCount + (liked ? 1 : -1)).clamp(0, 1 << 30),
    );
    _threads[index] = updated;
    return updated;
  }

  @override
  TiebaThread toggleFavoriteThread(String threadId) {
    final index = _threadIndex(threadId);
    final updated = _threads[index].copyWith(favorited: !_threads[index].favorited);
    _threads[index] = updated;
    return updated;
  }

  @override
  TiebaReply toggleLikeReply(String threadId, String replyId) {
    final threadIndex = _threadIndex(threadId);
    final thread = _threads[threadIndex];
    final replyIndex = thread.replies.indexWhere((reply) => reply.id == replyId);
    if (replyIndex < 0) throw StateError('reply not found: $replyId');
    final reply = thread.replies[replyIndex];
    final liked = !reply.liked;
    final updatedReply = reply.copyWith(
      liked: liked,
      likeCount: (reply.likeCount + (liked ? 1 : -1)).clamp(0, 1 << 30),
    );
    final replies = List<TiebaReply>.of(thread.replies);
    replies[replyIndex] = updatedReply;
    _threads[threadIndex] = thread.copyWith(replies: replies);
    return updatedReply;
  }

  @override
  TiebaThread addReply(String threadId, String authorId, String content) {
    final index = _threadIndex(threadId);
    final thread = _threads[index];
    final reply = TiebaReply(
      id: _newId('r'),
      authorId: authorId,
      content: content.trim(),
      createdAt: DateTime.now(),
      likeCount: 0,
    );
    final updated = thread.copyWith(replies: <TiebaReply>[...thread.replies, reply]);
    _threads[index] = updated;
    return updated;
  }

  @override
  TiebaThread createThread(String forumId, String authorId, String title, String content) {
    final forumIndex = _forums.indexWhere((forum) => forum.id == forumId);
    if (forumIndex < 0) throw StateError('forum not found: $forumId');
    final thread = TiebaThread(
      id: _newId('t'),
      forumId: forumId,
      authorId: authorId,
      title: title.trim(),
      content: content.trim(),
      createdAt: DateTime.now(),
      likeCount: 0,
    );
    _threads.insert(0, thread);
    final forum = _forums[forumIndex];
    _forums[forumIndex] = forum.copyWith(threadCount: forum.threadCount + 1);
    return thread;
  }
}
