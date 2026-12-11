import '../models.dart';
import 'tieba_http.dart';

/// 远程数据快照：一次连接时拉到的用户、吧与主题帖。
typedef RemoteSnapshot = ({List<TiebaUser> users, List<Forum> forums, List<TiebaThread> threads});

/// 楼中楼拉取结果。
typedef RemoteSubPosts = ({List<TiebaReply> replies, List<TiebaUser> users});

/// 通知拉取结果。
typedef RemoteNotifications = ({List<NotificationItem> items, List<TiebaUser> users});

/// 贴吧 JSON 接口数据源：路径与参数对照 TiebaLite 的接口定义
/// （OfficialTiebaApi / MiniTiebaApi / NewTiebaApi），响应做容错映射。
/// protobuf 接口阶段一不移植：发帖/回帖在远程模式下仅本地乐观更新。
class TiebaRemoteDataSource {
  TiebaRemoteDataSource(this.client);

  final TiebaHttpClient client;

  /// 首页推荐流：POST /c/f/excellent/personalized（MiniTiebaApi 确认过参数）。
  Future<RemoteSnapshot> fetchPersonalized({int page = 1}) async {
    final root = await client.postForm('/c/f/excellent/personalized', <String, String>{
      'load_type': '1',
      'pn': '$page',
      '_client_version': '8.0.8.0',
      'cuid_gid': '',
      'need_tags': '0',
      'page_thread_count': '15',
      'pre_ad_thread_count': '0',
      'sug_count': '0',
      'tag_code': '0',
      'q_type': '1',
      'need_forumlist': '0',
      'new_net_type': '1',
      'new_install': '0',
      'request_time': '${DateTime.now().millisecondsSinceEpoch}',
      'invoke_source': '',
      'scr_dip': '2.0',
      'scr_h': '800',
      'scr_w': '400',
    });
    final users = <String, TiebaUser>{};
    final forums = <String, Forum>{};
    final threads = <TiebaThread>[];
    for (final raw in _findList(root, const <String>['thread_list', 'thread', 'list', 'data'])) {
      final thread = _mapFeedThread(_asMap(raw), users, forums);
      if (thread.id.isNotEmpty) threads.add(thread);
    }
    return (users: users.values.toList(), forums: forums.values.toList(), threads: threads);
  }

  /// 主题详情与楼层：POST /c/f/pb/page（OfficialTiebaApi.threadContent 确认过参数）。
  Future<({TiebaThread thread, List<TiebaUser> users, Forum? forum})> fetchThreadPage(String threadId, {int page = 1}) async {
    final root = await client.postForm('/c/f/pb/page', <String, String>{
      'kz': threadId,
      'pn': '$page',
      'lz': '0',
      'st_type': 'tb_frslist',
      'back': '0',
      'floor_rn': '3',
      'mark': '0',
      'rn': '30',
      'with_floor': '1',
      'scr_dip': '2.0',
      'scr_h': '800',
      'scr_w': '400',
    });
    final users = <String, TiebaUser>{};
    final forumMap = _asMap(root['forum']);
    final forum = forumMap.isEmpty ? null : tiebaForumFromJson(forumMap);
    final threadMap = _asMap(root['thread']);
    final posts = _asList(root['post_list']);
    if (posts.isEmpty) {
      throw TiebaApiException('主题内容为空');
    }
    final replies = <TiebaReply>[];
    TiebaThread? base;
    for (var i = 0; i < posts.length; i++) {
      final post = _asMap(posts[i]);
      final author = _authorOf(post, users);
      final contentData = tiebaContentText(post['content']);
      final agreeNum = _agreeNumOf(post);
      if (i == 0) {
        final title = _str(threadMap, const <String>['title']);
        base = TiebaThread(
          id: threadId,
          forumId: forum?.id ?? _str(post, const <String>['fid', 'forum_id']),
          authorId: author.id,
          title: title.isNotEmpty ? title : _str(post, const <String>['title']),
          content: contentData.text,
          createdAt: _timeOf(post, const <String>['time', 'create_time']),
          likeCount: agreeNum,
          images: contentData.images,
        );
      } else {
        replies.add(TiebaReply(
          id: _str(post, const <String>['id', 'pid']),
          authorId: author.id,
          content: contentData.text,
          createdAt: _timeOf(post, const <String>['time', 'create_time']),
          likeCount: agreeNum,
          images: contentData.images,
          subReplies: _mapSubReplies(post, users),
        ));
      }
    }
    final first = base;
    if (first == null) throw TiebaApiException('主题内容为空');
    return (thread: first.copyWith(replies: replies), users: users.values.toList(), forum: forum);
  }

  /// 楼中楼列表：POST /c/f/pb/floor（OfficialTiebaApi.floor 确认过参数）。
  Future<RemoteSubPosts> fetchSubPosts(String threadId, String postId) async {
    final root = await client.postForm('/c/f/pb/floor', <String, String>{
      'kz': threadId,
      'pn': '1',
      'pid': postId,
      'rn': '20',
    });
    final users = <String, TiebaUser>{};
    final replies = <TiebaReply>[];
    for (final raw in _findList(root, const <String>['sub_post_list', 'list', 'data'])) {
      final post = _asMap(raw);
      final author = _authorOf(post, users);
      final contentData = tiebaContentText(post['content']);
      replies.add(TiebaReply(
        id: _str(post, const <String>['id', 'pid', 'spid']),
        authorId: author.id,
        content: contentData.text,
        createdAt: _timeOf(post, const <String>['time', 'create_time']),
        likeCount: _agreeNumOf(post),
        images: contentData.images,
      ));
    }
    return (replies: replies, users: users.values.toList());
  }

  /// 点赞/取消赞：POST /c/c/agree/opAgree（OfficialTiebaApi.agreeFlow 确认过参数）。
  /// opType：0 点赞，1 取消（agreeFlow 默认 agree_type=2）。
  Future<void> agree({required String threadId, String? postId, String forumId = '', required int opType, String tbs = ''}) async {
    final params = <String, String>{
      'thread_id': threadId,
      'op_type': '$opType',
      'obj_type': postId == null ? '1' : '3',
      'agree_type': '2',
      'cuid_gid': '',
      'forum_id': forumId,
      'personalized_rec_switch': '1',
      'tbs': tbs,
    };
    if (postId != null) params['post_id'] = postId;
    await client.postForm('/c/c/agree/opAgree', params);
  }

  /// 关注/取消关注用户：POST /c/c/user/follow 与 unfollow（参数已确认）。
  Future<void> setUserFollow({required String portrait, required bool follow, String tbs = ''}) async {
    await client.postForm(follow ? '/c/c/user/follow' : '/c/c/user/unfollow', <String, String>{
      'portrait': portrait,
      'tbs': tbs,
      '_client_version': '11.10.8.6',
      'authsid': 'null',
      'from_type': '2',
      'in_live': '0',
      'timestamp': '${DateTime.now().millisecondsSinceEpoch}',
    });
  }

  /// 当前登录用户信息（容错解析，失败返回 null，不阻断连接）。
  Future<TiebaUser?> fetchMyProfile() async {
    try {
      final root = await client.postForm('/c/u/user/profile', const <String, String>{});
      final userMap = _asMap(root['user']).isNotEmpty
          ? _asMap(root['user'])
          : (_asMap(root['profile']).isNotEmpty ? _asMap(root['profile']) : root);
      final user = tiebaUserFromJson(userMap);
      if (user.name.isEmpty) return null;
      return user;
    } catch (_) {
      return null;
    }
  }

  /// 通知：回复我的 / @我的 / 赞我的三个频道（NewTiebaApi 确认过路径与 pn 参数）。
  /// 单个频道失败不影响其余频道。
  Future<RemoteNotifications> fetchNotifications() async {
    const feeds = <({NotificationKind kind, String path})>[
      (kind: NotificationKind.reply, path: '/c/u/feed/replyme'),
      (kind: NotificationKind.at, path: '/c/u/feed/atme'),
      (kind: NotificationKind.agree, path: '/c/u/feed/agreeme'),
    ];
    final users = <String, TiebaUser>{};
    final items = <NotificationItem>[];
    for (final feed in feeds) {
      try {
        final root = await client.postForm(feed.path, const <String, String>{'pn': '0'});
        final list = _findList(root, const <String>['list', 'feed_list', 'msg_list', 'data']);
        for (var i = 0; i < list.length; i++) {
          final item = _asMap(list[i]);
          final fromUser = _authorOf(item, users);
          final contentData = tiebaContentText(item['content'] ?? item['post_content'] ?? item['text']);
          var title = _str(item, const <String>['title', 'thread_title']);
          if (title.isEmpty) {
            title = switch (feed.kind) {
              NotificationKind.reply => '${fromUser.name} 回复了你',
              NotificationKind.at => '${fromUser.name} @了你',
              NotificationKind.agree => '${fromUser.name} 赞了你',
              NotificationKind.system => '系统通知',
            };
          }
          final rawId = _str(item, const <String>['id', 'msg_id']);
          items.add(NotificationItem(
            id: rawId.isNotEmpty ? rawId : '${feed.path}-$i',
            kind: feed.kind,
            title: title,
            content: contentData.text,
            createdAt: _timeOf(item, const <String>['time', 'create_time']),
            fromUserId: fromUser.id,
            threadId: _str(item, const <String>['thread_id', 'tid', 'kz']),
          ));
        }
      } catch (_) {
        // 单个频道失败时跳过，不阻断其余频道与主流程。
      }
    }
    items.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return (items: items, users: users.values.toList());
  }

  TiebaUser _authorOf(Map<String, dynamic> item, Map<String, TiebaUser> sink) {
    final authorMap = _asMap(item['author']).isNotEmpty ? _asMap(item['author']) : _asMap(item['user']);
    final user = tiebaUserFromJson(authorMap.isEmpty ? <String, dynamic>{'name': _str(item, const <String>['author_name', 'user_name', 'name_show'])} : authorMap);
    sink[user.id] = user;
    return user;
  }

  TiebaThread _mapFeedThread(Map<String, dynamic> item, Map<String, TiebaUser> users, Map<String, Forum> forums) {
    final author = _authorOf(item, users);
    final forumRaw = item['forum'];
    final forum = forumRaw is Map
        ? tiebaForumFromJson(_asMap(forumRaw))
        : tiebaForumFromJson(<String, dynamic>{
            'forum_id': item['forum_id'] ?? item['fid'] ?? item['forumid'],
            'forum_name': _str(item, const <String>['forum_name', 'fname', 'forumname']),
          });
    if (forum.id.isNotEmpty) forums[forum.id] = forum;
    final contentData = tiebaContentText(item['content'] ?? item['first_post_content'] ?? item['abstract'] ?? item['text']);
    final extraImages = _asList(item['img'] ?? item['images']).whereType<String>().toList();
    final replyNum = _intOf(item, const <String>['reply_num', 'post_num', 'reply_count']);
    return TiebaThread(
      id: _str(item, const <String>['tid', 'thread_id', 'id']),
      forumId: forum.id,
      authorId: author.id,
      title: _str(item, const <String>['title']),
      content: contentData.text,
      createdAt: _timeOf(item, const <String>['create_time', 'time', 'last_time']),
      likeCount: _intOf(item, const <String>['agree_num', 'like_count', 'zan_num']),
      images: <String>[...contentData.images, ...extraImages],
      totalReplyCount: replyNum > 0 ? replyNum : null,
    );
  }

  List<TiebaReply> _mapSubReplies(Map<String, dynamic> post, Map<String, TiebaUser> users) {
    final container = _asMap(post['sub_post_list']);
    final list = _asList(container['sub_post_list'] ?? container['list'] ?? post['sub_post_list']);
    final replies = <TiebaReply>[];
    for (final raw in list) {
      final sub = _asMap(raw);
      final author = _authorOf(sub, users);
      final contentData = tiebaContentText(sub['content']);
      replies.add(TiebaReply(
        id: _str(sub, const <String>['id', 'pid', 'spid']),
        authorId: author.id,
        content: contentData.text,
        createdAt: _timeOf(sub, const <String>['time', 'create_time']),
        likeCount: _agreeNumOf(sub),
        images: contentData.images,
      ));
    }
    return replies;
  }
}

/// portrait 哈希转头像 URL（贴吧头像域名规则）。
String? tiebaPortraitUrl(String? portrait) {
  if (portrait == null || portrait.isEmpty) return null;
  return 'https://tb1.bdstatic.com/tb/portrait/item/$portrait';
}

TiebaUser tiebaUserFromJson(Map<String, dynamic> m) {
  final portrait = _str(m, const <String>['portrait']);
  final rawAvatar = _str(m, const <String>['avatar', 'avatar_url', 'head_img']);
  final fallbackId = _str(m, const <String>['name_show', 'name', 'user_name']);
  final id = _str(m, const <String>['id', 'user_id', 'uid']);
  final resolvedId = id.isNotEmpty ? id : fallbackId;
  return TiebaUser(
    id: resolvedId,
    name: fallbackId.isNotEmpty ? fallbackId : resolvedId,
    level: _intOf(m, const <String>['level', 'user_level', 'level_id']),
    signature: _str(m, const <String>['signature', 'sign', 'introduce']).trim(),
    colorSeed: _seedFromString(resolvedId.isEmpty ? 'unknown' : resolvedId),
    avatarUrl: rawAvatar.startsWith('http') ? rawAvatar : tiebaPortraitUrl(portrait),
    portrait: portrait.isEmpty ? null : portrait,
  );
}

Forum tiebaForumFromJson(Map<String, dynamic> m) {
  final name = _str(m, const <String>['forum_name', 'name', 'fname']);
  final id = _str(m, const <String>['forum_id', 'fid', 'id']);
  final rawAvatar = _str(m, const <String>['avatar', 'forum_avatar', 'avatar_url']);
  return Forum(
    id: id.isNotEmpty ? id : name,
    name: name,
    description: _str(m, const <String>['forum_desc', 'description', 'desc', 'introduce']),
    memberCount: _intOf(m, const <String>['member_num', 'member_count', 'user_num']),
    threadCount: _intOf(m, const <String>['thread_num', 'thread_count', 'post_num']),
    colorSeed: _seedFromString(name.isEmpty ? id : name),
    avatarUrl: rawAvatar.startsWith('http') ? rawAvatar : null,
  );
}

/// 贴吧正文抽取：纯文本直接返回；富文本数组按类型拼接文本（0/2 型）与图片（3 型）。
({String text, List<String> images}) tiebaContentText(dynamic content) {
  if (content == null) return (text: '', images: const <String>[]);
  if (content is String) return (text: content, images: const <String>[]);
  if (content is List) {
    final buffer = StringBuffer();
    final images = <String>[];
    for (final raw in content) {
      final item = _asMap(raw);
      final type = item['type']?.toString() ?? '0';
      if (type == '3') {
        final url = _str(item, const <String>['c', 'src', 'url']);
        if (url.startsWith('http')) images.add(url);
      } else {
        final text = _str(item, const <String>['text', 'c']);
        if (text.isNotEmpty) buffer.write(text);
      }
    }
    return (text: buffer.toString(), images: images);
  }
  return (text: content.toString(), images: const <String>[]);
}

int _seedFromString(String value) {
  var hash = 0;
  for (final unit in value.codeUnits) {
    hash = (hash * 31 + unit) & 0x7fffffff;
  }
  return 0xFF000000 | (hash & 0x00FFFFFF);
}

Map<String, dynamic> _asMap(dynamic value) {
  if (value is Map<String, dynamic>) return value;
  if (value is Map) return value.map((key, entry) => MapEntry(key.toString(), entry));
  return const <String, dynamic>{};
}

List<dynamic> _asList(dynamic value) => value is List ? value : const <dynamic>[];

String _str(Map<String, dynamic> map, List<String> keys) {
  for (final key in keys) {
    final value = map[key];
    if (value == null) continue;
    final text = value.toString().trim();
    if (text.isNotEmpty && text != 'null') return text;
  }
  return '';
}

int _intOf(Map<String, dynamic> map, List<String> keys) {
  for (final key in keys) {
    final value = map[key];
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) {
      final parsed = int.tryParse(value);
      if (parsed != null) return parsed;
    }
  }
  return 0;
}

DateTime _timeOf(Map<String, dynamic> map, List<String> keys) {
  var value = _intOf(map, keys);
  if (value <= 0) return DateTime.now();
  if (value > 100000000000) return DateTime.fromMillisecondsSinceEpoch(value);
  value = value * 1000;
  return DateTime.fromMillisecondsSinceEpoch(value);
}

int _agreeNumOf(Map<String, dynamic> post) {
  final fromNested = _intOf(_asMap(post['agree']), const <String>['agree_num']);
  if (fromNested > 0) return fromNested;
  return _intOf(post, const <String>['agree_num', 'like_count', 'zan_num']);
}

List<dynamic> _findList(Map<String, dynamic> root, List<String> keys) {
  for (final key in keys) {
    final value = root[key];
    if (value is List) return value;
  }
  for (final key in keys) {
    final nested = _asMap(root[key]);
    for (final innerKey in keys) {
      final value = nested[innerKey];
      if (value is List) return value;
    }
  }
  return const <dynamic>[];
}
