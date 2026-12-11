import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../api/tieba_api.dart';
import '../api/tieba_http.dart';
import '../models.dart';
import '../repositories/empty_repository.dart';
import '../repositories/tieba_repository.dart';
import '../theme.dart';

/// 应用级状态：持有数据快照、主题设置与当前用户。
/// 本地模式走仓库层种子数据；远程模式（填入 BDUSS 连接后）列表换成真实接口数据，
/// 互动先本地乐观更新，再异步调用已确认参数的接口（点赞、关注用户）；失败只记录 remoteError，不回滚 UI。
/// 发帖/回帖/收藏帖的远程写入在 TiebaLite 里走 protobuf 或未确认字段格式，阶段一仅本地更新。
class FeibaState extends ChangeNotifier {
  FeibaState(this.repository) {
    _reload();
    _seedNotifications();
    if (repository is EmptyTiebaRepository) {
      unawaited(_loadAnonymousFeed());
    }
  }

  final TiebaRepository repository;

  ThemeMode themeMode = ThemeMode.system;
  Color seedColor = feibaSeedColors.first;
  double textScale = 1.0;
  String currentUserId = 'u_me';

  List<String> searchHistory = <String>[];
  final Map<String, int> _forumSortTypes = <String, int>{};

  int defaultSortType = 0;

  int forumSortType(String forumId) => _forumSortTypes[forumId] ?? defaultSortType;

  void setDefaultSortType(int value) {
    defaultSortType = value;
    notifyListeners();
  }

  int imageLoadType = 0;

  void setImageLoadType(int value) {
    imageLoadType = value;
    notifyListeners();
  }

  bool hideBlockedContent = false;

  void setHideBlockedContent(bool value) {
    hideBlockedContent = value;
    notifyListeners();
  }

  final Set<String> blockedUserIds = <String>{};
  final List<String> historyForumIds = <String>[];

  bool isBlocked(String userId) => blockedUserIds.contains(userId);

  void toggleBlockUser(String userId) {
    if (!blockedUserIds.remove(userId)) blockedUserIds.add(userId);
    notifyListeners();
  }

  void recordForumHistory(String forumId) {
    if (incognitoMode) return;
    if (historyForumIds.contains(forumId)) historyForumIds.remove(forumId);
    historyForumIds.insert(0, forumId);
    notifyListeners();
  }

  void clearForumHistory() {
    historyForumIds.clear();
    notifyListeners();
  }
  List<TiebaUser> users = <TiebaUser>[];
  List<Forum> forums = <Forum>[];
  List<TiebaThread> threads = <TiebaThread>[];
  List<NotificationItem> notifications = <NotificationItem>[];
  List<String> historyThreadIds = <String>[];

  String bduss = '';
  String stoken = '';
  String tbs = '';
  String uid = '';
  bool remoteMode = false;
  bool loadingRemote = false;
  String? remoteError;
  String restoreMessage = '';
  String syncMessage = '';
  String persistDetail = '';

  TiebaRemoteDataSource? _remote;

  final Map<String, int> _threadPages = <String, int>{};
  final Map<String, int> _forumPages = <String, int>{};
  int _personalizedPage = 1;

  bool get loggedIn => bduss.isNotEmpty;

  int get unreadNotificationCount => notifications.where((item) => !item.read).length;

  void _reload() {
    users = repository.users();
    forums = repository.forums();
    threads = repository.allThreads();
  }

  void _seedNotifications() {
    const kinds = <NotificationKind>[NotificationKind.reply, NotificationKind.agree, NotificationKind.at];
    final items = <NotificationItem>[];
    final sample = threads.take(6).toList();
    for (var i = 0; i < sample.length; i++) {
      final thread = sample[i];
      final author = userById(thread.authorId);
      final kind = kinds[i % kinds.length];
      final title = switch (kind) {
        NotificationKind.reply => '${author.name} 回复了你关注的主题',
        NotificationKind.agree => '${author.name} 赞了你的回复',
        NotificationKind.at => '${author.name} 在主题里 @了你',
        NotificationKind.system => '系统通知',
      };
      items.add(NotificationItem(
        id: 'seed-notif-$i',
        kind: kind,
        title: title,
        content: thread.title,
        createdAt: thread.createdAt,
        fromUserId: thread.authorId,
        threadId: thread.id,
      ));
    }
    notifications = items;
  }

  void reload() {
    if (remoteMode) {
      notifyListeners();
      return;
    }
    _reload();
    _seedNotifications();
    notifyListeners();
  }

  TiebaUser get currentUser => userById(currentUserId);

  TiebaUser userById(String userId) {
    if (users.isEmpty) {
      return TiebaUser(id: userId, name: userId, level: 0, signature: '', colorSeed: 0xFF2F7D6B);
    }
    return users.firstWhere((user) => user.id == userId, orElse: () => users.first);
  }

  Forum forumById(String forumId) {
    if (forums.isEmpty) {
      return Forum(id: forumId, name: forumId, description: '', memberCount: 0, threadCount: 0, colorSeed: 0xFF2F7D6B);
    }
    return forums.firstWhere((forum) => forum.id == forumId, orElse: () => forums.first);
  }

  TiebaThread threadById(String threadId) {
    if (threads.isEmpty) {
      return TiebaThread(id: threadId, forumId: '', authorId: currentUserId, title: '', content: '', createdAt: DateTime.now(), likeCount: 0);
    }
    return threads.firstWhere((thread) => thread.id == threadId, orElse: () => threads.first);
  }

  List<Forum> get followedForums => forums.where((forum) => forum.isFollowing).toList();

  List<TiebaThread> get favoriteThreads {
    return threads.where((thread) => thread.favorited).toList();
  }

  List<TiebaThread> get historyThreads {
    final byId = <String, TiebaThread>{for (final thread in threads) thread.id: thread};
    return historyThreadIds.map((id) => byId[id]).whereType<TiebaThread>().toList();
  }

  List<TiebaThread> threadsOfForum(String forumId) {
    return threads.where((thread) => thread.forumId == forumId).toList();
  }

  List<TiebaThread> threadsOfUser(String userId) {
    return threads.where((thread) => thread.authorId == userId).toList();
  }

  bool incognitoMode = false;
  bool hideMedia = false;
  bool showFollowedOnly = false;
  int defaultStartPage = 0;
  String forumFabFunction = 'post';
  bool amoledDark = false;
  bool useWebview = true;
  bool useCustomTabs = true;
  bool checkCiUpdate = false;
  bool oksignSlowMode = false;
  bool oksignUseOfficial = false;
  bool oksignFailAutoStop = false;
  bool autoSignEnabled = false;
  String autoSignTime = '08:00';

  void setIncognitoMode(bool value) { incognitoMode = value; notifyListeners(); }
  void setHideMedia(bool value) { hideMedia = value; notifyListeners(); }
  void setShowFollowedOnly(bool value) { showFollowedOnly = value; notifyListeners(); }
  void setDefaultStartPage(int value) { defaultStartPage = value; notifyListeners(); }
  void setForumFabFunction(String value) { forumFabFunction = value; notifyListeners(); }
  void setAmoledDark(bool value) { amoledDark = value; notifyListeners(); }
  void setUseWebview(bool value) { useWebview = value; notifyListeners(); }
  void setUseCustomTabs(bool value) { useCustomTabs = value; notifyListeners(); }
  void setCheckCiUpdate(bool value) { checkCiUpdate = value; notifyListeners(); }
  void setOksignSlowMode(bool value) { oksignSlowMode = value; notifyListeners(); }
  void setOksignUseOfficial(bool value) { oksignUseOfficial = value; notifyListeners(); }
  void setOksignFailAutoStop(bool value) { oksignFailAutoStop = value; notifyListeners(); }
  void setAutoSignEnabled(bool value) { autoSignEnabled = value; notifyListeners(); }
  void setAutoSignTime(String value) { autoSignTime = value; notifyListeners(); }

  void recordHistory(String threadId) {
    if (threadId.isEmpty || incognitoMode) return;
    historyThreadIds = <String>[threadId, ...historyThreadIds.where((id) => id != threadId)].take(30).toList();
    notifyListeners();
  }

  void clearHistory() {
    historyThreadIds = <String>[];
    notifyListeners();
  }

  void markAllNotificationsRead() {
    if (notifications.every((item) => item.read)) return;
    notifications = notifications.map((item) => item.copyWith(read: true)).toList();
    notifyListeners();
  }

  /// 未登录默认行为（对照 TiebaLite）：先走匿名推荐流（personalized 不要求 BDUSS），
  /// 失败就保持空状态，不注入种子假数据。
  Future<void> _loadAnonymousFeed() async {
    if (loadingRemote) return;
    loadingRemote = true;
    notifyListeners();
    final client = TiebaHttpClient(bduss: '');
    final remote = TiebaRemoteDataSource(client);
    try {
      final snapshot = await remote.fetchPersonalized();
      if (snapshot.threads.isEmpty) {
        throw TiebaApiException('匿名推荐流为空');
      }
      if (bduss.isNotEmpty) {
        // 已有凭据恢复/连接在途时，匿名结果不再覆盖登录态数据。
        client.close();
        return;
      }
      users = snapshot.users;
      forums = snapshot.forums;
      threads = snapshot.threads.map(_preserveThreadExtras).toList();
      notifications = <NotificationItem>[];
      _personalizedPage = 1;
      _remote = remote;
      remoteMode = true;
      remoteError = null;
    } catch (error) {
      client.close();
      remoteError = error.toString();
    } finally {
      loadingRemote = false;
      notifyListeners();
    }
  }

  /// 连接真实接口：拉推荐流（必需），个人资料与通知尽力而为；失败回退种子数据并记录 remoteError。
  Future<bool> connectRemote({required String bdussInput, required String stokenInput, String uidInput = ''}) async {
    final bdussValue = bdussInput.trim();
    final stokenValue = stokenInput.trim();
    if (bdussValue.isEmpty) {
      remoteError = 'BDUSS 不能为空';
      notifyListeners();
      return false;
    }
    bduss = bdussValue;
    stoken = stokenValue;
    loadingRemote = true;
    remoteError = null;
    notifyListeners();
    final client = TiebaHttpClient(bduss: bdussValue, stoken: stokenValue);
    if (uidInput.isNotEmpty) {
      uid = uidInput;
      client.uid = uidInput;
    }
    final remote = TiebaRemoteDataSource(client);
    try {
      final snapshot = await remote.fetchPersonalized();
      if (snapshot.threads.isEmpty) {
        throw TiebaApiException('推荐流为空，可能 BDUSS 已失效或签名参数被拒绝');
      }
      final usersMap = <String, TiebaUser>{for (final user in snapshot.users) user.id: user};
      final loginInfo = await remote.fetchLoginInfo();
      if (loginInfo != null) {
        uid = loginInfo.uid;
        client.uid = loginInfo.uid;
        if (loginInfo.tbs.isNotEmpty) tbs = loginInfo.tbs;
      }
      final profile = await remote.fetchMyProfile(tbs: tbs, uid: uid);
      if (profile != null) {
        usersMap[profile.id] = profile;
        currentUserId = profile.id;
        uid = profile.id;
        client.uid = profile.id;
      } else {
        final fallbackId = uid.isNotEmpty ? uid : 'me';
        final fallbackName = (loginInfo != null && loginInfo.nameShow.isNotEmpty) ? loginInfo.nameShow : '我（已连接）';
        usersMap.putIfAbsent(fallbackId, () => TiebaUser(id: fallbackId, name: fallbackName, level: 0, signature: '贴吧账号已连接', colorSeed: 0xFF2F7D6B, portrait: loginInfo?.portrait ?? ''));
        currentUserId = fallbackId;
      }
      try {
        tbs = await client.fetchTbs();
      } catch (_) {
        tbs = '';
      }
      try {
        final remoteNotifications = await remote.fetchNotifications();
        for (final user in remoteNotifications.users) {
          usersMap[user.id] = user;
        }
        if (remoteNotifications.items.isNotEmpty) notifications = remoteNotifications.items;
      } catch (_) {
        // 通知尽力而为，失败不阻断连接。
      }
      final forumMap = <String, Forum>{for (final forum in snapshot.forums) forum.id: forum};
      var likedCount = 0;
      var storeCount = 0;
      var mineCount = 0;
      final syncFailures = <String>[];
      if (uid.isNotEmpty) {
        try {
          final liked = await remote.fetchLikedForums(uid);
          likedCount = liked.length;
          for (final forum in liked) {
            forumMap[forum.id] = forum;
          }
        } catch (error) {
          syncFailures.add('关注列表：$error');
        }
      }
      final mergedThreads = snapshot.threads.map(_preserveThreadExtras).toList();
      if (uid.isNotEmpty) {
        try {
          final storeThreads = (await remote.fetchThreadStore(uid)).threads;
          storeCount = storeThreads.length;
          final indexById = <String, int>{for (var i = 0; i < mergedThreads.length; i++) mergedThreads[i].id: i};
          for (final stored in storeThreads) {
            final index = indexById[stored.id];
            if (index != null) {
              mergedThreads[index] = mergedThreads[index].copyWith(favorited: true);
            } else {
              mergedThreads.add(stored);
            }
          }
        } catch (error) {
          syncFailures.add('收藏列表：$error');
        }
      }
      if (uid.isNotEmpty) {
        try {
          final mine = (await remote.fetchUserPosts(uid)).threads;
          mineCount = mine.length;
          final existingIds = mergedThreads.map((thread) => thread.id).toSet();
          mergedThreads.addAll(mine.where((thread) => !existingIds.contains(thread.id)));
        } catch (error) {
          syncFailures.add('我的主题：$error');
        }
      }
      syncMessage = uid.isEmpty ? '未取得账号 uid，同步跳过' : '同步结果：关注吧 $likedCount 个，收藏 $storeCount 篇，我的主题 $mineCount 篇${syncFailures.isEmpty ? '' : '；失败：${syncFailures.join('；')}'}';
      users = usersMap.values.toList();
      forums = forumMap.values.toList();
      threads = mergedThreads;
      _remote = remote;
      remoteMode = true;
      loadingRemote = false;
      remoteError = null;
      historyThreadIds = <String>[];
      _personalizedPage = 1;
      _threadPages.clear();
      _forumPages.clear();
      unawaited(_persistCredentials());
      notifyListeners();
      return true;
    } catch (error) {
      client.close();
      _remote = null;
      remoteMode = false;
      loadingRemote = false;
      remoteError = error.toString();
      currentUserId = 'u_me';
      _reload();
      _seedNotifications();
      if (repository is EmptyTiebaRepository) {
        unawaited(_loadAnonymousFeed());
      }
      notifyListeners();
      return false;
    }
  }

  void disconnectRemote() {
    _remote?.client.close();
    _remote = null;
    bduss = '';
    stoken = '';
    tbs = '';
    uid = '';
    unawaited(_clearPersistedCredentials());
    remoteMode = false;
    remoteError = null;
    currentUserId = 'u_me';
    historyThreadIds = <String>[];
    _reload();
    _seedNotifications();
    if (repository is EmptyTiebaRepository) {
      unawaited(_loadAnonymousFeed());
    }
    notifyListeners();
  }

  Future<void> refreshRemoteFeed() async {
    final remote = _remote;
    if (!remoteMode || remote == null) return;
    loadingRemote = true;
    notifyListeners();
    try {
      final snapshot = await remote.fetchPersonalized();
      _mergeUsers(snapshot.users);
      for (final forum in snapshot.forums) {
        final index = forums.indexWhere((item) => item.id == forum.id);
        final following = index >= 0 ? forums[index].isFollowing : forum.isFollowing;
        final updated = forum.copyWith(isFollowing: following);
        if (index >= 0) {
          forums[index] = updated;
        } else {
          forums = <Forum>[...forums, updated];
        }
      }
      threads = snapshot.threads.map(_preserveThreadExtras).toList();
      _personalizedPage = 1;
      remoteError = null;
    } catch (error) {
      remoteError = error.toString();
    } finally {
      loadingRemote = false;
      notifyListeners();
    }
  }

  final Set<String> topForumIds = <String>{};

  bool isTopForum(String forumId) => topForumIds.contains(forumId);

  void toggleTopForum(String forumId) {
    if (!topForumIds.remove(forumId)) topForumIds.add(forumId);
    notifyListeners();
  }

  String get serviceCuid => _remote?.client.deviceIds.cuid ?? '';

  String get serviceCuidGalaxy2 => _remote?.client.deviceIds.cuidGalaxy2 ?? '';

  Future<void> refreshNotifications() async {
    final remote = _remote;
    if (!remoteMode || remote == null || !loggedIn) return;
    try {
      final snapshot = await remote.fetchNotifications();
      final userById = <String, TiebaUser>{for (final user in users) user.id: user};
      for (final user in snapshot.users) {
        userById[user.id] = user;
      }
      users = userById.values.toList();
      notifications = snapshot.items;
      remoteError = null;
    } catch (error) {
      remoteError = error.toString();
    }
    notifyListeners();
  }

  Future<void> jumpThreadPage(String threadId, int page, {bool seeLz = false, bool desc = false}) async {
    final remote = _remote;
    if (!remoteMode || remote == null) return;
    try {
      final result = await remote.fetchThreadPage(threadId, page: page, seeLz: seeLz, desc: desc);
      _mergeUsers(result.users);
      _threadPages[threadId] = page;
      final index = threads.indexWhere((thread) => thread.id == threadId);
      if (index >= 0) {
        threads[index] = _preserveThreadExtras(result.thread);
      } else {
        threads.insert(0, result.thread);
      }
      remoteError = null;
    } catch (error) {
      remoteError = error.toString();
    }
    notifyListeners();
  }

  final Set<String> whiteUserIds = <String>{};

  bool isWhite(String userId) => whiteUserIds.contains(userId);

  void toggleWhiteUser(String userId) {
    if (!whiteUserIds.remove(userId)) whiteUserIds.add(userId);
    notifyListeners();
  }

  final Map<String, List<TiebaThread>> _userThreadsByUser = <String, List<TiebaThread>>{};
  final Map<String, List<TiebaThread>> _userPostsByUser = <String, List<TiebaThread>>{};
  final Set<String> _loadedUserThreadIds = <String>{};
  final Set<String> _loadedUserPostIds = <String>{};

  List<TiebaThread> userPostsOf(String userId) => _userPostsByUser[userId] ?? const <TiebaThread>[];

  List<TiebaThread> profileThreadsOf(String userId) {
    final remoteThreads = _userThreadsByUser[userId];
    if (remoteThreads != null && remoteThreads.isNotEmpty) return remoteThreads;
    return threadsOfUser(userId);
  }

  Future<void> loadUserThreads(String userId) async {
    if (userId.isEmpty || _loadedUserThreadIds.contains(userId)) return;
    _loadedUserThreadIds.add(userId);
    final remote = _remote;
    if (!remoteMode || remote == null) return;
    try {
      final snapshot = await remote.fetchUserPosts(userId, isThread: true);
      _mergeUsers(snapshot.users);
      _userThreadsByUser[userId] = snapshot.threads.map(_preserveThreadExtras).toList();
      remoteError = null;
    } catch (error) {
      remoteError = error.toString();
    }
    notifyListeners();
  }

  Future<void> loadUserPosts(String userId) async {
    if (userId.isEmpty || _loadedUserPostIds.contains(userId)) return;
    _loadedUserPostIds.add(userId);
    final remote = _remote;
    if (!remoteMode || remote == null) return;
    try {
      final snapshot = await remote.fetchUserPosts(userId, isThread: false);
      _mergeUsers(snapshot.users);
      _userPostsByUser[userId] = snapshot.threads.map(_preserveThreadExtras).toList();
      remoteError = null;
    } catch (error) {
      remoteError = error.toString();
    }
    notifyListeners();
  }

  Future<void> refreshUserProfile(String userId) async {
    final remote = _remote;
    if (!remoteMode || remote == null || userId.isEmpty) return;
    try {
      final user = await remote.fetchMyProfile(tbs: tbs, uid: userId);
      if (user == null) return;
      final index = users.indexWhere((item) => item.id == userId);
      if (index >= 0) {
        users[index] = user;
      } else {
        users.insert(0, user);
      }
      remoteError = null;
    } catch (error) {
      remoteError = error.toString();
    }
    notifyListeners();
  }

  Future<({List<TiebaUser> users, int total, String tips})> fetchFollowList(String uid, int page) async {
    final remote = _remote;
    final targetUid = uid.isEmpty ? currentUserId : uid;
    if (!remoteMode || remote == null || targetUid.isEmpty) {
      final local = users.where((user) => user.isFollowing).toList();
      return (users: local, total: local.length, tips: '');
    }
    final result = await remote.fetchFollowList(targetUid, page);
    _mergeUsers(result.users);
    return result;
  }

  Future<void> refreshMyProfile() async {
    final remote = _remote;
    if (!remoteMode || remote == null || !loggedIn || uid.isEmpty) return;
    try {
      final profileUser = await remote.fetchMyProfile(tbs: tbs, uid: uid);
      if (profileUser == null) return;
      final index = users.indexWhere((user) => user.id == uid);
      if (index >= 0) {
        users[index] = profileUser;
      } else {
        users.insert(0, profileUser);
      }
      currentUserId = uid;
      remoteError = null;
    } catch (error) {
      remoteError = error.toString();
    }
    notifyListeners();
  }

  Future<void> refreshHomeForums() async {
    final remote = _remote;
    if (!remoteMode || remote == null || !loggedIn || uid.isEmpty) return;
    try {
      final liked = await remote.fetchForumGuide(tbs);
      final byId = <String, Forum>{for (final forum in forums) forum.id: forum};
      for (final forum in liked) {
        byId[forum.id] = forum;
      }
      forums = byId.values.toList();
      remoteError = null;
    } catch (error) {
      remoteError = error.toString();
    }
    notifyListeners();
  }

  Future<void> refreshThread(String threadId, {bool seeLz = false, bool desc = false}) async {
    final remote = _remote;
    if (!remoteMode || remote == null) return;
    try {
      final result = await remote.fetchThreadPage(threadId, seeLz: seeLz, desc: desc);
      _mergeUsers(result.users);
      final forum = result.forum;
      if (forum != null && forum.id.isNotEmpty) {
        final forumIndex = forums.indexWhere((item) => item.id == forum.id);
        if (forumIndex >= 0) {
          forums[forumIndex] = forum.copyWith(isFollowing: forums[forumIndex].isFollowing, memberCount: forum.memberCount, threadCount: forum.threadCount);
        } else {
          forums = <Forum>[...forums, forum];
        }
      }
      final preserved = _preserveThreadExtras(result.thread);
      final index = threads.indexWhere((thread) => thread.id == threadId);
      if (index >= 0) {
        threads[index] = preserved;
      } else {
        threads = <TiebaThread>[preserved, ...threads];
      }
      _threadPages[threadId] = 1;
      remoteError = null;
      notifyListeners();
    } catch (error) {
      remoteError = error.toString();
      notifyListeners();
    }
  }

  Future<List<TiebaReply>> fetchSubPosts(String threadId, String replyId) async {
    final threadIndex = threads.indexWhere((thread) => thread.id == threadId);
    TiebaReply? target;
    if (threadIndex >= 0) {
      for (final reply in threads[threadIndex].replies) {
        if (reply.id == replyId) target = reply;
      }
    }
    final remote = _remote;
    if (!remoteMode || remote == null) return target?.subReplies ?? const <TiebaReply>[];
    try {
      final result = await remote.fetchSubPosts(threadId, replyId);
      _mergeUsers(result.users);
      if (threadIndex >= 0) {
        final thread = threads[threadIndex];
        final replies = thread.replies.map((reply) => reply.id == replyId ? reply.copyWith(subReplies: result.replies) : reply).toList();
        threads[threadIndex] = thread.copyWith(replies: replies);
      }
      notifyListeners();
      return result.replies;
    } catch (error) {
      remoteError = error.toString();
      notifyListeners();
      return target?.subReplies ?? const <TiebaReply>[];
    }
  }

  final Map<String, List<TiebaThread>> _goodThreadsByForum = <String, List<TiebaThread>>{};
  final Map<String, int> _goodForumPages = <String, int>{};

  List<TiebaThread> goodThreadsOfForum(String forumId) {
    final remoteThreads = _goodThreadsByForum[forumId];
    if (remoteThreads != null && remoteThreads.isNotEmpty) return remoteThreads;
    if (remoteMode) return const <TiebaThread>[];
    final local = threadsOfForum(forumId).toList();
    local.sort((a, b) => b.likeCount.compareTo(a.likeCount));
    return local;
  }

  Future<void> refreshForumGoodThreads(String forumId, {bool loadMore = false}) async {
    final remote = _remote;
    if (!remoteMode || remote == null) return;
    final forum = forumById(forumId);
    final page = loadMore ? (_goodForumPages[forumId] ?? 1) : 1;
    try {
      final snapshot = await remote.fetchForumThreads(forum.name, forumId: forumId, page: page, isGood: true, goodClassifyId: selectedGoodClassifyOf(forumId));
      _mergeUsers(snapshot.users);
      _goodForumPages[forumId] = page + 1;
      final fresh = snapshot.threads.map(_preserveThreadExtras).toList();
      if (page == 1) {
        _goodThreadsByForum[forumId] = fresh;
      } else {
        final existing = (_goodThreadsByForum[forumId] ?? const <TiebaThread>[]).map((thread) => thread.id).toSet();
        _goodThreadsByForum[forumId] = <TiebaThread>[...?_goodThreadsByForum[forumId], ...fresh.where((thread) => !existing.contains(thread.id))];
      }
      remoteError = null;
    } catch (error) {
      remoteError = error.toString();
    }
    notifyListeners();
  }

  final Map<String, List<GoodClassify>> _goodClassifiesByForum = <String, List<GoodClassify>>{};
  final Map<String, String> _selectedGoodClassifyByForum = <String, String>{};

  List<GoodClassify> goodClassifiesOf(String forumId) => _goodClassifiesByForum[forumId] ?? const <GoodClassify>[];

  String selectedGoodClassifyOf(String forumId) => _selectedGoodClassifyByForum[forumId] ?? '';

  Future<void> refreshGoodClassifies(String forumId) async {
    final remote = _remote;
    if (!remoteMode || remote == null) return;
    try {
      _goodClassifiesByForum[forumId] = await remote.fetchGoodClassifies(forumById(forumId).name);
      remoteError = null;
    } catch (error) {
      remoteError = error.toString();
    }
    notifyListeners();
  }

  void selectGoodClassify(String forumId, String classifyId) {
    _selectedGoodClassifyByForum[forumId] = classifyId;
    notifyListeners();
    unawaited(refreshForumGoodThreads(forumId));
  }

  /// 拉取/续拉单个吧的主题列表（page 计数内部维护；sortType 切换时回到第一页）。
  Future<void> refreshForumThreads(String forumId, {int? sortType}) async {
    final remote = _remote;
    if (!remoteMode || remote == null) return;
    final forum = forumById(forumId);
    if (sortType != null && sortType != forumSortType(forumId)) {
      _forumSortTypes[forumId] = sortType;
      _forumPages[forumId] = 1;
    }
    final effectiveSortType = forumSortType(forumId);
    final page = _forumPages[forumId] ?? 1;
    try {
      final snapshot = await remote.fetchForumThreads(forum.name, forumId: forumId, page: page, sortType: effectiveSortType);
      _mergeUsers(snapshot.users);
      _forumPages[forumId] = page + 1;
      final fresh = snapshot.threads.map(_preserveThreadExtras).toList();
      if (page == 1) {
        threads = <TiebaThread>[...threads.where((thread) => thread.forumId != forumId), ...fresh];
      } else {
        final existingIds = threads.map((thread) => thread.id).toSet();
        threads = <TiebaThread>[...threads, ...fresh.where((thread) => !existingIds.contains(thread.id))];
      }
      remoteError = null;
    } catch (error) {
      remoteError = error.toString();
    }
    notifyListeners();
  }

  /// 主题页加载下一页回复。
  Future<void> loadMoreReplies(String threadId) async {
    final remote = _remote;
    if (!remoteMode || remote == null) return;
    final index = threads.indexWhere((thread) => thread.id == threadId);
    if (index < 0) return;
    final next = (_threadPages[threadId] ?? 1) + 1;
    try {
      final result = await remote.fetchThreadPage(threadId, page: next);
      _mergeUsers(result.users);
      _threadPages[threadId] = next;
      final old = threads[index];
      final existing = old.replies.map((reply) => reply.id).toSet();
      final added = result.thread.replies.where((reply) => !existing.contains(reply.id)).toList();
      threads[index] = old.copyWith(replies: <TiebaReply>[...old.replies, ...added]);
      remoteError = null;
    } catch (error) {
      remoteError = error.toString();
    }
    notifyListeners();
  }

  /// 首页推荐流加载下一页。
  Future<void> loadMorePersonalized() async {
    final remote = _remote;
    if (!remoteMode || remote == null || loadingRemote) return;
    final page = _personalizedPage + 1;
    loadingRemote = true;
    notifyListeners();
    try {
      final snapshot = await remote.fetchPersonalized(page: page);
      _mergeUsers(snapshot.users);
      for (final forum in snapshot.forums) {
        final index = forums.indexWhere((item) => item.id == forum.id);
        if (index >= 0) {
          forums[index] = forum.copyWith(isFollowing: forums[index].isFollowing);
        } else {
          forums = <Forum>[...forums, forum];
        }
      }
      final existingIds = threads.map((thread) => thread.id).toSet();
      threads = <TiebaThread>[...threads, ...snapshot.threads.where((thread) => !existingIds.contains(thread.id)).map(_preserveThreadExtras)];
      _personalizedPage = page;
      remoteError = null;
    } catch (error) {
      remoteError = error.toString();
    } finally {
      loadingRemote = false;
      notifyListeners();
    }
  }

  /// 服务端搜索（结果中的用户与吧并入本地列表以便页面查找）。
  Future<RemoteSearch> searchRemote(String keyword, {int threadSort = 5}) async {
    final remote = _remote;
    if (!remoteMode || remote == null) {
      return (forums: <Forum>[], threads: <TiebaThread>[], users: <TiebaUser>[]);
    }
    try {
      final result = await remote.searchAll(keyword, threadSort: threadSort);
      _mergeUsers(result.users);
      for (final forum in result.forums) {
        final index = forums.indexWhere((item) => item.id == forum.id);
        if (index >= 0) {
          forums[index] = forum.copyWith(isFollowing: forums[index].isFollowing);
        } else {
          forums = <Forum>[...forums, forum];
        }
      }
      notifyListeners();
      return result;
    } catch (error) {
      remoteError = error.toString();
      notifyListeners();
      return (forums: <Forum>[], threads: <TiebaThread>[], users: <TiebaUser>[]);
    }
  }

  /// 给单个吧签到（需登录）。
  Future<bool> signOneForum(String forumId) async {
    final remote = _remote;
    if (!loggedIn || remote == null) return false;
    try {
      await remote.signForum(forumName: forumById(forumId).name, tbs: tbs);
      return true;
    } catch (error) {
      remoteError = error.toString();
      notifyListeners();
      return false;
    }
  }

  /// 给全部已关注吧签到，返回成功个数。
  Future<int> signAllFollowed() async {
    if (oksignUseOfficial) {
      final remote = _remote;
      if (remote == null || followedForums.isEmpty) return 0;
      try {
        await remote.signForumsOfficial(followedForums.map((forum) => forum.id).toList(), tbs);
        return followedForums.length;
      } catch (error) {
        remoteError = error.toString();
        notifyListeners();
        return 0;
      }
    }
    var ok = 0;
    for (final forum in followedForums) {
      final success = await signOneForum(forum.id);
      if (success) {
        ok++;
      } else if (oksignFailAutoStop) {
        break;
      }
      if (oksignSlowMode) {
        await Future<void>.delayed(const Duration(milliseconds: 800));
      }
    }
    return ok;
  }

  /// 通知等入口打开不在当前列表中的主题时，先远程拉取并并入列表。
  Future<void> ensureThreadLoaded(String threadId) async {
    if (threadId.isEmpty || threads.any((thread) => thread.id == threadId)) return;
    final remote = _remote;
    if (!remoteMode || remote == null) return;
    try {
      final result = await remote.fetchThreadPage(threadId);
      _mergeUsers(result.users);
      final forum = result.forum;
      if (forum != null) {
        final index = forums.indexWhere((item) => item.id == forum.id);
        if (index >= 0) {
          forums[index] = forum.copyWith(isFollowing: forums[index].isFollowing);
        } else {
          forums = <Forum>[...forums, forum];
        }
      }
      threads = <TiebaThread>[...threads, result.thread];
      _threadPages[threadId] = 1;
      remoteError = null;
    } catch (error) {
      remoteError = error.toString();
    }
    notifyListeners();
  }

  Future<List<File>> _credentialFiles() async {
    final files = <File>[];
    void addFile(String? path) {
      if (path == null || path.isEmpty) return;
      if (files.any((file) => file.path == path)) return;
      files.add(File(path));
    }

    try {
      final dir = await getApplicationSupportDirectory();
      addFile('${dir.path}${Platform.pathSeparator}feiba_credentials.json');
    } catch (_) {
      addFile(null);
    }
    try {
      final dir = await getApplicationDocumentsDirectory();
      addFile('${dir.path}${Platform.pathSeparator}Feiba${Platform.pathSeparator}feiba_credentials.json');
    } catch (_) {
      addFile(null);
    }
    final local = Platform.environment['LOCALAPPDATA'];
    if (local != null && local.isNotEmpty) {
      addFile('$local${Platform.pathSeparator}Feiba${Platform.pathSeparator}feiba_credentials.json');
    }
    final roaming = Platform.environment['APPDATA'];
    if (roaming != null && roaming.isNotEmpty) {
      addFile('$roaming${Platform.pathSeparator}Feiba${Platform.pathSeparator}feiba_credentials.json');
    }
    addFile('${Directory(Platform.resolvedExecutable).parent.path}${Platform.pathSeparator}feiba_credentials.json');
    addFile('${Directory.systemTemp.path}${Platform.pathSeparator}feiba_credentials.json');
    return files;
  }

  Future<void> _persistCredentials() async {
    var saved = false;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('feiba_bduss', bduss);
      await prefs.setString('feiba_stoken', stoken);
      await prefs.setString('feiba_uid', uid);
      await prefs.setString('feiba_tbs', tbs);
      saved = true;
    } catch (error) {
      persistDetail = 'prefs失败：$error';
    }
    if (!saved) {
      try {
        final payload = jsonEncode(<String, String>{'bduss': bduss, 'stoken': stoken, 'uid': uid, 'tbs': tbs});
        for (final file in await _credentialFiles()) {
          try {
            await file.parent.create(recursive: true);
            await file.writeAsString(payload);
            persistDetail = '文件已保存：${file.path}';
            saved = true;
            break;
          } catch (error) {
            persistDetail = '${file.path}：$error';
          }
        }
      } catch (error) {
        persistDetail = '文件保存异常：$error';
      }
    }
    if (!saved) {
      restoreMessage = '保存登录凭据失败：$persistDetail';
      notifyListeners();
    }
  }

  Future<({String bduss, String stoken, String uid})> readStoredCredentials() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedBduss = prefs.getString('feiba_bduss') ?? '';
      if (savedBduss.isNotEmpty) {
        return (bduss: savedBduss, stoken: prefs.getString('feiba_stoken') ?? '', uid: prefs.getString('feiba_uid') ?? '');
      }
    } catch (_) {
      // 回退到凭据文件。
    }
    try {
      for (final file in await _credentialFiles()) {
        try {
          if (!await file.exists()) continue;
          final decoded = jsonDecode(await file.readAsString());
          if (decoded is Map) {
            final storedBduss = decoded['bduss']?.toString() ?? '';
            if (storedBduss.isNotEmpty) {
              return (bduss: storedBduss, stoken: decoded['stoken']?.toString() ?? '', uid: decoded['uid']?.toString() ?? '');
            }
          }
        } catch (_) {
          addFileNull();
        }
      }
    } catch (_) {
      // 无可用存储时返回空凭据。
    }
    return (bduss: '', stoken: '', uid: '');
  }

  Future<void> _clearPersistedCredentials() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('feiba_bduss');
      await prefs.remove('feiba_stoken');
      await prefs.remove('feiba_uid');
      await prefs.remove('feiba_tbs');
    } catch (_) {
      // 偏好通道不可用时只清文件兜底。
    }
    try {
      for (final file in await _credentialFiles()) {
        try {
          if (await file.exists()) await file.delete();
        } catch (_) {
          addFileNull();
        }
      }
    } catch (_) {
      // 无文件存储时静默跳过。
    }
  }

  Future<String> credentialStoreDiagnostic() async {
    var prefsOk = false;
    try {
      final prefs = await SharedPreferences.getInstance();
      prefs.getString('feiba_bduss');
      prefsOk = true;
    } catch (_) {
      prefsOk = false;
    }
    try {
      final files = await _credentialFiles();
      if (files.isEmpty) return '凭据存储：prefs ${prefsOk ? '可用' : '不可用'}，文件路径不可用';
      for (final file in files) {
        if (await file.exists()) {
          return '凭据存储：prefs ${prefsOk ? '可用' : '不可用'}，文件已落盘 ${file.path}${persistDetail.isEmpty ? '' : '；上次保存：$persistDetail'}';
        }
      }
      return '凭据存储：prefs ${prefsOk ? '可用' : '不可用'}，文件尚未落盘（首选 ${files.first.path}）${persistDetail.isEmpty ? '' : '；上次保存：$persistDetail'}';
    } catch (error) {
      return '凭据存储检查失败：$error';
    }
  }

  void addFileNull() {}

  /// 启动时恢复上次保存的登录凭据（由 FeibaApp 初始化调用）。
  void restorePersistedCredentials({required String bdussInput, required String stokenInput, required String uidInput}) {
    bduss = bdussInput;
    stoken = stokenInput;
    uid = uidInput;
  }

  void setRestoreMessage(String message) {
    restoreMessage = message;
    notifyListeners();
  }

  TiebaThread _preserveThreadExtras(TiebaThread incoming) {
    final index = threads.indexWhere((thread) => thread.id == incoming.id);
    if (index < 0) return incoming;
    final old = threads[index];
    return incoming.copyWith(
      liked: old.liked,
      favorited: old.favorited,
      replies: incoming.replies.isNotEmpty ? incoming.replies : old.replies,
      images: incoming.images.isNotEmpty ? incoming.images : old.images,
      totalReplyCount: old.totalReplyCount ?? incoming.totalReplyCount,
    );
  }

  void _mergeUsers(Iterable<TiebaUser> incoming) {
    for (final user in incoming) {
      final index = users.indexWhere((item) => item.id == user.id);
      if (index >= 0) {
        users[index] = user;
      } else {
        users = <TiebaUser>[...users, user];
      }
    }
  }

  void _runRemote(Future<void> Function() action) {
    unawaited(() async {
      try {
        await action();
      } catch (error) {
        remoteError = error.toString();
        notifyListeners();
      }
    }());
  }

  void _mutate(void Function() action) {
    action();
    _reload();
    notifyListeners();
  }

  void toggleFollowForum(String forumId) {
    if (!remoteMode) {
      _mutate(() => repository.toggleFollowForum(forumId));
      return;
    }
    final index = forums.indexWhere((forum) => forum.id == forumId);
    if (index < 0) return;
    final forum = forums[index];
    final following = !forum.isFollowing;
    forums[index] = forum.copyWith(isFollowing: following, memberCount: (forum.memberCount + (following ? 1 : -1)).clamp(0, 1 << 30));
    notifyListeners();
    final remote = _remote;
    if (remote != null && loggedIn) {
      _runRemote(() => remote.setForumFollow(forumId: forum.id, forumName: forum.name, follow: following, tbs: tbs));
    }
  }

  void toggleFollowUser(String userId) {
    if (!remoteMode) {
      _mutate(() => repository.toggleFollowUser(userId));
      return;
    }
    final index = users.indexWhere((user) => user.id == userId);
    if (index < 0) return;
    final user = users[index];
    final updated = user.copyWith(isFollowing: !user.isFollowing);
    users[index] = updated;
    notifyListeners();
    final portrait = user.portrait;
    final remote = _remote;
    if (portrait != null && portrait.isNotEmpty && remote != null && loggedIn) {
      _runRemote(() => remote.setUserFollow(portrait: portrait, follow: updated.isFollowing, tbs: tbs));
    }
  }

  void toggleLikeThread(String threadId) {
    if (!remoteMode) {
      _mutate(() => repository.toggleLikeThread(threadId));
      return;
    }
    final index = threads.indexWhere((thread) => thread.id == threadId);
    if (index < 0) return;
    final thread = threads[index];
    final liked = !thread.liked;
    final updated = thread.copyWith(liked: liked, likeCount: (thread.likeCount + (liked ? 1 : -1)).clamp(0, 1 << 30));
    threads[index] = updated;
    notifyListeners();
    final remote = _remote;
    if (remote != null && loggedIn) {
      _runRemote(() => remote.agree(threadId: threadId, forumId: thread.forumId, opType: liked ? 0 : 1, tbs: tbs));
    }
  }

  void toggleFavoriteThread(String threadId) {
    if (!remoteMode) {
      _mutate(() => repository.toggleFavoriteThread(threadId));
      return;
    }
    final index = threads.indexWhere((thread) => thread.id == threadId);
    if (index < 0) return;
    threads[index] = threads[index].copyWith(favorited: !threads[index].favorited);
    notifyListeners();
    final remote = _remote;
    if (remote != null && loggedIn) {
      final nowFavorited = threads[index].favorited;
      _runRemote(() => nowFavorited ? remote.addStore(threadId, threadId, tbs) : remote.removeStore(threadId, tbs));
    }
  }

  void toggleLikeReply(String threadId, String replyId) {
    if (!remoteMode) {
      _mutate(() => repository.toggleLikeReply(threadId, replyId));
      return;
    }
    final threadIndex = threads.indexWhere((thread) => thread.id == threadId);
    if (threadIndex < 0) return;
    final thread = threads[threadIndex];
    TiebaReply? updatedReply;
    final replies = thread.replies.map((reply) {
      if (reply.id != replyId) return reply;
      final liked = !reply.liked;
      final updated = reply.copyWith(liked: liked, likeCount: (reply.likeCount + (liked ? 1 : -1)).clamp(0, 1 << 30));
      updatedReply = updated;
      return updated;
    }).toList();
    threads[threadIndex] = thread.copyWith(replies: replies);
    notifyListeners();
    final remote = _remote;
    final likedNow = updatedReply?.liked ?? false;
    if (remote != null && loggedIn) {
      _runRemote(() => remote.agree(threadId: threadId, postId: replyId, forumId: thread.forumId, opType: likedNow ? 0 : 1, tbs: tbs));
    }
  }

  void addReply(String threadId, String content, {String quoteId = ''}) {
    if (!remoteMode) {
      _mutate(() => repository.addReply(threadId, currentUserId, content));
      return;
    }
    final index = threads.indexWhere((thread) => thread.id == threadId);
    if (index < 0) return;
    final thread = threads[index];
    final reply = TiebaReply(
      id: 'local_reply_${DateTime.now().microsecondsSinceEpoch}',
      authorId: currentUserId,
      content: content,
      createdAt: DateTime.now(),
      likeCount: 0,
    );
    threads[index] = thread.copyWith(
      replies: <TiebaReply>[...thread.replies, reply],
      totalReplyCount: thread.totalReplyCount == null ? null : thread.totalReplyCount! + 1,
    );
    notifyListeners();
    final remote = _remote;
    if (remote != null && loggedIn) {
      final forum = forumById(thread.forumId);
      _runRemote(() => remote.addReply(forumId: thread.forumId, forumName: forum.name, threadId: threadId, content: content, tbs: tbs, quoteId: quoteId));
    }
  }

  void createThread({required String forumId, required String title, required String content}) {
    if (!remoteMode) {
      _mutate(() => repository.createThread(forumId, currentUserId, title, content));
      return;
    }
    final thread = TiebaThread(
      id: 'local_thread_${DateTime.now().microsecondsSinceEpoch}',
      forumId: forumId,
      authorId: currentUserId,
      title: title,
      content: content,
      createdAt: DateTime.now(),
      likeCount: 0,
    );
    threads = <TiebaThread>[thread, ...threads];
    notifyListeners();
    final remote = _remote;
    if (remote != null && loggedIn) {
      final forum = forumById(forumId);
      _runRemote(() => remote.addThread(forumId: forumId, forumName: forum.name, title: title, content: content, nameShow: currentUser.name, tbs: tbs));
    }
  }

  void renameCurrentUser(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    if (!remoteMode) {
      _mutate(() => repository.renameUser(currentUserId, trimmed));
      return;
    }
    final index = users.indexWhere((user) => user.id == currentUserId);
    if (index >= 0) users[index] = users[index].copyWith(name: trimmed);
    notifyListeners();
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

  void clearSearchHistory() {
    searchHistory = <String>[];
    notifyListeners();
  }

  void removeSearchHistory(String query) {
    searchHistory = searchHistory.where((item) => item != query).toList();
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
