import 'dart:convert';

import '../models.dart';
import 'tieba_http.dart';

/// 远程数据快照：一次连接时拉到的用户、吧与主题帖。
typedef RemoteSnapshot = ({List<TiebaUser> users, List<Forum> forums, List<TiebaThread> threads});

/// 楼中楼拉取结果。
typedef RemoteSubPosts = ({List<TiebaReply> replies, List<TiebaUser> users});

/// 通知拉取结果。
typedef RemoteNotifications = ({List<NotificationItem> items, List<TiebaUser> users});

/// 服务端搜索结果。
typedef RemoteSearch = ({List<Forum> forums, List<TiebaUser> users, List<TiebaThread> threads});

/// 登录接口返回的账号要点。
typedef RemoteLoginInfo = ({String uid, String nameShow, String tbs, String portrait});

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
  Future<({TiebaThread thread, List<TiebaUser> users, Forum? forum})> fetchThreadPage(String threadId, {int page = 1, bool seeLz = false, bool desc = false}) async {
    final root = await client.postForm('/c/f/pb/page', <String, String>{
      'kz': threadId,
      'pn': '$page',
      'lz': seeLz ? '1' : '0',
      if (desc) 'last': '1',
      if (desc) 'r': '1',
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
          liked: _intOf(_asMap(post['agree']), const <String>['has_agree']) == 1,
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

  /// 登录信息：POST /c/s/login（bdusstoken=BDUSS|null），返回 uid/tbs/昵称（容错，失败返回 null）。
  Future<RemoteLoginInfo?> fetchLoginInfo() async {
    try {
      final root = await client.postForm('/c/s/login', <String, String>{
        'bdusstoken': '${client.bduss}|null',
        'channel_id': '',
        'channel_uid': '',
        '_client_version': '11.10.8.6',
        'authsid': 'null',
      }, common: false, includeBduss: false, headers: const <String, String>{'User-Agent': 'bdtb for Android 11.10.8.6', 'Cookie': 'ka=open'});
      final user = _asMap(root['user']);
      final anti = _asMap(root['anti']);
      final loginUid = _str(user, const <String>['id', 'user_id', 'uid']);
      if (loginUid.isEmpty) return null;
      return (uid: loginUid, nameShow: _str(user, const <String>['name_show', 'name']), tbs: _str(anti, const <String>['tbs']), portrait: _str(user, const <String>['portrait']));
    } catch (_) {
      return null;
    }
  }

  /// 关注列表：POST /c/u/follow/followList（pn, uid）。
  Future<({List<TiebaUser> users, int total, String tips})> fetchFollowList(String uid, int page) async {
    final root = await client.postForm('/c/u/follow/followList', <String, String>{
      'pn': '$page',
      'uid': uid,
    });
    final users = <TiebaUser>[];
    for (final raw in _findList(root, const <String>['user_list', 'list', 'data', 'users', 'follow_list'])) {
      final user = tiebaUserFromJson(_asMap(raw));
      if (user.id.isNotEmpty) users.add(user);
    }
    return (
      users: users,
      total: _intOf(root, const <String>['total', 'total_num', 'follow_num', 'count']),
      tips: _str(root, const <String>['tips', 'tip', 'tips_text']),
    );
  }

  /// 我的主题帖：POST /c/u/feed/userpost（MiniTiebaApi.userPost，is_thread=1）。
  Future<RemoteSnapshot> fetchUserPosts(String uid, {int page = 1, bool isThread = true}) async {
    final root = await client.postForm('/c/u/feed/userpost', <String, String>{
      'uid': uid,
      'pn': '$page',
      'is_thread': isThread ? '1' : '0',
      'rn': '20',
      'need_content': '1',
      '_client_version': '7.2.0.0',
      'from': '1021636m',
      'subapp_type': 'mini',
    }, stParams: true, headers: const <String, String>{'User-Agent': 'bdtb for Android 7.2.0.0', 'Cookie': 'ka=open'});
    final users = <String, TiebaUser>{};
    final forums = <String, Forum>{};
    final threads = <TiebaThread>[];
    for (final raw in _findList(root, const <String>['post_list', 'thread_list', 'list', 'data'])) {
      final item = _asMap(raw);
      if (isThread && _str(item, const <String>['is_thread']) == '0') continue;
      final normalized = <String, dynamic>{...item};
      normalized['tid'] ??= item['thread_id'];
      final thread = _mapFeedThread(normalized, users, forums).copyWith(authorId: uid);
      if (thread.id.isNotEmpty) threads.add(thread);
    }
    return (users: users.values.toList(), forums: forums.values.toList(), threads: threads);
  }

  /// 当前登录用户信息：优先官方 profile（带 tbs/uid），失败用网页版 profile 补昵称头像。
  Future<TiebaUser?> fetchMyProfile({String tbs = '', String uid = ''}) async {
    try {
      final root = await client.postForm('/c/u/user/profile', <String, String>{
        'tbs': tbs,
        'uid': uid,
        'is_from_usercenter': '1',
        'need_post_count': '1',
        'page': '1',
        'pn': '1',
        '_client_version': '11.10.8.6',
      }, headers: const <String, String>{'User-Agent': 'bdtb for Android 11.10.8.6'});
      final user = tiebaUserFromJson(_asMap(root['user']));
      if (user.name.isNotEmpty) return user;
    } catch (_) {
      // 回退到网页版资料。
    }
    try {
      final root = await client.getWebJson('/mg/o/profile', query: const <String, String>{'format': 'json', 'eqid': '', 'refer': ''});
      final data = _asMap(root['data']);
      final userMap = _asMap(data['user']).isNotEmpty ? _asMap(data['user']) : _asMap(root['user']);
      final fromWeb = tiebaUserFromJson(<String, dynamic>{
        'id': uid,
        'name_show': _str(userMap, const <String>['name_show', 'name']),
        'portrait': _str(userMap, const <String>['portrait']),
        'intro': _str(userMap, const <String>['intro']),
      });
      if (fromWeb.name.isNotEmpty) return fromWeb;
    } catch (_) {
      // 两条路径都失败返回 null。
    }
    return null;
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

  /// 精华分类：POST /c/f/frs/page 响应 forum.good_classify（class_id/class_name）。
  Future<List<GoodClassify>> fetchGoodClassifies(String forumName) async {
    final root = await client.postForm('/c/f/frs/page', <String, String>{
      'kw': forumName,
      'pn': '1',
      'sort_type': '0',
      'is_good': '1',
      'q_type': '2',
      'st_type': 'tb_forumlist',
      'with_group': '0',
      'rn': '1',
      'scr_dip': '2.0',
      'scr_h': '800',
      'scr_w': '400',
      '_client_version': '7.2.0.0',
      'from': '1021636m',
      'subapp_type': 'mini',
    }, stParams: true, headers: const <String, String>{'User-Agent': 'bdtb for Android 7.2.0.0', 'Cookie': 'ka=open'});
    final forum = _asMap(_asMap(root)['forum']);
    final result = <GoodClassify>[];
    for (final raw in _findList(forum, const <String>['good_classify'])) {
      final item = _asMap(raw);
      final id = _str(item, const <String>['class_id']);
      final name = _str(item, const <String>['class_name']);
      if (id.isNotEmpty && name.isNotEmpty) result.add(GoodClassify(id: id, name: name));
    }
    return result;
  }

  /// 吧内主题列表：POST /c/f/frs/page（MiniTiebaApi.forumPage，sort_type 0=按回复时间）。
  Future<RemoteSnapshot> fetchForumThreads(String forumName, {String forumId = '', int page = 1, int sortType = 0, bool isGood = false, String goodClassifyId = ''}) async {
    final root = await client.postForm('/c/f/frs/page', <String, String>{
      'kw': forumName,
      'pn': '$page',
      'sort_type': '$sortType',
      if (isGood) 'is_good': '1',
      if (goodClassifyId.isNotEmpty) 'cid': goodClassifyId,
      'q_type': '2',
      'st_type': 'tb_forumlist',
      'with_group': '0',
      'rn': '30',
      'scr_dip': '2.0',
      'scr_h': '800',
      'scr_w': '400',
      '_client_version': '7.2.0.0',
      'from': '1021636m',
      'subapp_type': 'mini',
    }, stParams: true, headers: const <String, String>{'User-Agent': 'bdtb for Android 7.2.0.0', 'Cookie': 'ka=open'});
    final users = <String, TiebaUser>{};
    final forums = <String, Forum>{};
    final threads = <TiebaThread>[];
    for (final raw in _findList(root, const <String>['thread_list', 'thread', 'list', 'data'])) {
      final thread = _mapFeedThread(_asMap(raw), users, forums, forceForumId: forumId.isEmpty ? null : forumId);
      if (thread.id.isNotEmpty) threads.add(thread);
    }
    return (users: users.values.toList(), forums: forums.values.toList(), threads: threads);
  }

  /// 服务端搜索：网页端吧/帖/人三个接口，任一失败不影响其余。
  Future<RemoteSearch> searchAll(String keyword, {int threadSort = 5}) async {
    final users = <String, TiebaUser>{};
    final forums = <String, Forum>{};
    final threads = <TiebaThread>[];
    try {
      final root = await client.getWebJson('/mo/q/search/forum', query: <String, String>{'word': keyword});
      for (final raw in _findList(root, const <String>['forum_list', 'list', 'data', 'forums'])) {
        final forum = tiebaForumFromJson(_asMap(raw));
        if (forum.id.isNotEmpty) forums[forum.id] = forum;
      }
    } catch (_) {
      // 吧搜索失败时跳过。
    }
    try {
      final root = await client.getWebJson('/mo/q/search/thread', query: <String, String>{'word': keyword, 'pn': '1', 'st': '$threadSort', 'tt': '0', 'ct': '2'});
      for (final raw in _findList(root, const <String>['thread_list', 'thread', 'list', 'data'])) {
        final thread = _mapFeedThread(_asMap(raw), users, forums);
        if (thread.id.isNotEmpty) threads.add(thread);
      }
    } catch (_) {
      // 帖子搜索失败时跳过。
    }
    try {
      final root = await client.getWebJson('/mo/q/search/user', query: <String, String>{'word': keyword, '_client_version': '8.0.8.0'});
      for (final raw in _findList(root, const <String>['user_list', 'list', 'data', 'users'])) {
        final user = tiebaUserFromJson(_asMap(raw));
        if (user.id.isNotEmpty) users[user.id] = user;
      }
    } catch (_) {
      // 用户搜索失败时跳过。
    }
    return (forums: forums.values.toList(), threads: threads, users: users.values.toList());
  }

  /// 回复主题：POST /c/c/post/add（OfficialTiebaApi.addPostFlow 的 JSON 字段；TiebaLite 实际发帖走 protobuf）。
  Future<void> addReply({required String forumId, required String forumName, required String threadId, required String content, required String tbs, String quoteId = ''}) async {
    final params = <String, String>{
      'content': content,
      'fid': forumId,
      'kw': forumName,
      'tbs': tbs,
      'tid': threadId,
      'reply_uid': 'null',
      'anonymous': '1',
      'authsid': 'null',
      'barrage_time': '0',
      'can_no_forum': '0',
      'entrance_type': '0',
      'from_fourm_id': 'null',
      'is_ad': '0',
      'is_barrage': '0',
      'is_feedback': '0',
      'new_vcode': '1',
      'post_from': '3',
      'takephoto_num': '0',
      'v_fid': '',
      'v_fname': '',
      'vcode_tag': '12',
      '_client_version': '11.10.8.6',
    };
    if (quoteId.isNotEmpty) params['quote_id'] = quoteId;
    await client.postForm('/c/c/post/add', params, common: false, headers: <String, String>{'User-Agent': 'bdtb for Android 11.10.8.6', if (client.uid.isNotEmpty) 'client_user_token': client.uid});
  }

  /// 发表主题：POST /c/c/thread/add（MiniTiebaApi.addThreadFlow 的 JSON 字段）。
  Future<void> addThread({required String forumId, required String forumName, required String title, required String content, required String nameShow, required String tbs}) async {
    await client.postForm('/c/c/thread/add', <String, String>{
      'content': content,
      'kw': forumName,
      'fid': forumId,
      'title': title,
      'is_hide': '0',
      'is_ntitle': '1',
      'is_feedback': '0',
      'reply_uid': 'null',
      'takephoto_num': '0',
      'z_id': '',
      'name_show': nameShow,
      'entrance_type': '1',
      'vcode_tag': '12',
      'new_vcode': '1',
      'anonymous': '1',
      'call_from': '2',
      'can_no_forum': '0',
      'cuid_gid': '',
      'tbs': tbs,
      '_client_version': '11.10.8.6',
    }, common: false, headers: <String, String>{'User-Agent': 'bdtb for Android 11.10.8.6', if (client.uid.isNotEmpty) 'client_user_token': client.uid});
  }

  /// 收藏列表：POST /c/f/post/threadstore（NewTiebaApi.threadStore，offset=页码*每页数）。
  Future<RemoteSnapshot> fetchThreadStore(String uid, {int page = 0}) async {
    final root = await client.postForm('/c/f/post/threadstore', <String, String>{'rn': '30', 'offset': '${page * 30}', 'user_id': uid, '_client_version': '8.2.2', 'from': 'baidu_appstore'}, stParams: true, headers: const <String, String>{'User-Agent': 'bdtb for Android 8.2.2', 'Cookie': 'ka=open'});
    final users = <String, TiebaUser>{};
    final forums = <String, Forum>{};
    final threads = <TiebaThread>[];
    for (final raw in _findList(root, const <String>['store_thread', 'thread_list', 'thread', 'list', 'data'])) {
      final item = _asMap(raw);
      final normalized = <String, dynamic>{...item};
      final authorRaw = item['author'];
      if (authorRaw is Map) {
        final author = _asMap(authorRaw);
        final normalizedAuthor = <String, dynamic>{...author};
        normalizedAuthor['id'] ??= author['lz_uid'];
        normalizedAuthor['portrait'] ??= author['user_portrait'];
        normalized['author'] = normalizedAuthor;
      }
      final media = item['media'];
      if (media is List) {
        normalized['images'] = media.map((entry) => _str(_asMap(entry), const <String>['big_pic'])).where((url) => url.startsWith('http')).toList();
      }
      final thread = _mapFeedThread(normalized, users, forums);
      if (thread.id.isNotEmpty) threads.add(thread.copyWith(favorited: true));
    }
    return (users: users.values.toList(), forums: forums.values.toList(), threads: threads);
  }

  /// 收藏主题：POST /c/c/post/addstore，data 为 CollectDataBean(pid,tid,status,type) 的 Gson JSON 数组（对照 MixedTiebaApiImpl.addStore）。
  Future<void> addStore(String threadId, String postId, String tbs) async {
    final data = jsonEncode(<dynamic>[<String, dynamic>{'pid': threadId, 'tid': postId, 'status': '0', 'type': '0'}]);
    await client.postForm('/c/c/post/addstore', <String, String>{'data': data, 'tbs': tbs, '_client_version': '8.2.2', 'from': 'baidu_appstore'}, stParams: true, headers: const <String, String>{'User-Agent': 'bdtb for Android 8.2.2', 'Cookie': 'ka=open'});
  }

  Future<void> removeStore(String threadId, String tbs) async {
    await client.postForm('/c/c/post/rmstore', <String, String>{'tid': threadId, 'tbs': tbs, '_client_version': '8.2.2', 'from': 'baidu_appstore'}, stParams: true, headers: const <String, String>{'User-Agent': 'bdtb for Android 8.2.2', 'Cookie': 'ka=open'});
  }

  /// 关注/取消关注吧：POST /c/c/forum/like 与 unlike（MiniTiebaApi，fid/kw/tbs）。
  Future<void> setForumFollow({required String forumId, required String forumName, required bool follow, required String tbs}) async {
    await client.postForm(follow ? '/c/c/forum/like' : '/c/c/forum/unlike', <String, String>{'fid': forumId, 'kw': forumName, 'tbs': tbs});
  }

  /// 吧签到：POST /c/c/forum/sign（MiniTiebaApi.signAsync，kw/tbs）。
  /// 官方一键签到：POST /c/c/forum/msign（forum_ids 逗号分隔，一次签全部关注吧）。
  Future<void> signForumsOfficial(List<String> forumIds, String tbs) async {
    await client.postForm('/c/c/forum/msign', <String, String>{
      'forum_ids': forumIds.join(','),
      'tbs': tbs,
      'stoken': client.stoken,
      'user_id': client.uid,
      '_client_version': '11.10.8.6',
      'authsid': 'null',
    });
  }

  Future<void> signForum({required String forumName, required String tbs}) async {
    await client.postForm('/c/c/forum/sign', <String, String>{'kw': forumName, 'tbs': tbs});
  }

  /// 我关注的吧列表：POST /c/f/forum/like（OfficialTiebaApi.userLikeForumFlow 列表接口）。
  /// 首页关注吧列表：POST /c/f/forum/forumGuide（OfficialTiebaApi.forumGuideFlow，
  /// Mixed allForumGuideFlow 分页拉满 like_forum）。
  Future<List<Forum>> fetchForumGuide(String tbs) async {
    final forums = <Forum>[];
    var pageNo = 1;
    while (pageNo <= 10) {
      final root = await client.postForm('/c/f/forum/forumGuide', <String, String>{
        'sort_type': '3',
        'call_from': '4',
        'page_no': '$pageNo',
        'res_num': '50',
        'top_forum_num': '0',
        'tbs': tbs,
        'stoken': client.stoken,
      });
      final items = _findList(root, const <String>['like_forum']);
      for (final raw in items) {
        final item = _asMap(raw);
        forums.add(tiebaForumFromJson(item).copyWith(isFollowing: true, isSigned: _intOf(item, const <String>['is_sign']) == 1));
      }
      if (root['like_forum_has_more'] != true) break;
      pageNo++;
    }
    return forums;
  }

  Future<List<Forum>> fetchLikedForums(String uid) async {
    Map<String, dynamic> root;
    try {
      root = await client.postForm('/c/f/forum/like', <String, String>{'page_no': '1', 'page_size': '50', 'uid': uid, '_client_version': '7.2.0.0', 'from': '1021636m', 'subapp_type': 'mini'}, stParams: true, headers: const <String, String>{'User-Agent': 'bdtb for Android 7.2.0.0', 'Cookie': 'ka=open'});
    } catch (_) {
      root = await client.postForm('/c/f/forum/like', <String, String>{'page_no': '1', 'page_size': '50', 'uid': uid, '_client_version': '8.0.8.0'});
    }
    final forums = <String, Forum>{};
    void collect(dynamic value) {
      if (value is List) {
        for (final raw in value) {
          final forum = tiebaForumFromJson(_asMap(raw)).copyWith(isFollowing: true);
          if (forum.id.isNotEmpty) forums[forum.id] = forum;
        }
      } else if (value is Map) {
        value.values.forEach(collect);
      }
    }

    for (final key in const <String>['forum_list', 'common_forum_list', 'like_forum_list', 'list', 'forums', 'data']) {
      collect(root[key]);
    }
    return forums.values.toList();
  }

  TiebaUser _authorOf(Map<String, dynamic> item, Map<String, TiebaUser> sink) {
    final authorMap = _asMap(item['author']).isNotEmpty ? _asMap(item['author']) : _asMap(item['user']);
    final user = tiebaUserFromJson(authorMap.isEmpty ? <String, dynamic>{'name': _str(item, const <String>['author_name', 'user_name', 'name_show'])} : authorMap);
    sink[user.id] = user;
    return user;
  }

  TiebaThread _mapFeedThread(Map<String, dynamic> item, Map<String, TiebaUser> users, Map<String, Forum> forums, {String? forceForumId}) {
    final author = _authorOf(item, users);
    final forumRaw = item['forum'];
    final forum = forumRaw is Map
        ? tiebaForumFromJson(_asMap(forumRaw))
        : tiebaForumFromJson(<String, dynamic>{
            'forum_id': item['forum_id'] ?? item['fid'] ?? item['forumid'],
            'forum_name': _str(item, const <String>['forum_name', 'fname', 'forumname']),
          });
    if (forceForumId == null && forum.id.isNotEmpty) forums[forum.id] = forum;
    final contentData = tiebaContentText(item['content'] ?? item['first_post_content'] ?? item['abstract'] ?? item['text']);
    final extraImages = _asList(item['img'] ?? item['images']).whereType<String>().toList();
    final replyNum = _intOf(item, const <String>['reply_num', 'post_num', 'reply_count']);
    return TiebaThread(
      id: _str(item, const <String>['tid', 'thread_id', 'id']),
      forumId: forceForumId ?? forum.id,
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
  if (portrait.startsWith('http://') || portrait.startsWith('https://')) return portrait;
  return 'http://tb.himg.baidu.com/sys/portrait/item/$portrait';
}

TiebaUser tiebaUserFromJson(Map<String, dynamic> m) {
  final portrait = _str(m, const <String>['portrait']);
  final rawAvatar = _str(m, const <String>['avatar', 'avatar_url', 'head_img']);
  final fallbackId = _str(m, const <String>['name_show', 'name', 'user_name']);
  final id = _str(m, const <String>['id', 'user_id', 'uid']);
  final resolvedId = id.isNotEmpty ? id : fallbackId;
  var level = _intOf(m, const <String>['level', 'user_level', 'level_id']);
  if (level == 0) {
    level = _intOf(_asMap(m['user_growth']), const <String>['level_id', 'level']);
  }
  return TiebaUser(
    id: resolvedId,
    name: fallbackId.isNotEmpty ? fallbackId : resolvedId,
    level: level,
    signature: _str(m, const <String>['signature', 'sign', 'introduce', 'intro']).trim(),
    followingCount: _intOf(m, const <String>['concern_num', 'follow_num', 'following_num']),
    fansCount: _intOf(m, const <String>['fans_num', 'follower_num', 'followers_num']),
    postCount: _intOf(m, const <String>['post_num', 'reply_num']),
    hasConcerned: _intOf(m, const <String>['has_concerned', 'concerned']),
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
    description: _str(m, const <String>['forum_desc', 'description', 'desc', 'introduce', 'slogan']),
    memberCount: _intOf(m, const <String>['member_num', 'member_count', 'user_num']),
    threadCount: _intOf(m, const <String>['thread_num', 'thread_count', 'post_num']),
    colorSeed: _seedFromString(name.isEmpty ? id : name),
    avatarUrl: tiebaPortraitUrl(rawAvatar),
    levelId: _intOf(m, const <String>['level_id', 'levelId']),
    hotNum: _intOf(m, const <String>['hot_num', 'hotNum']),
    isSigned: _intOf(m, const <String>['is_sign', 'isSigned', 'signed']) != 0,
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
