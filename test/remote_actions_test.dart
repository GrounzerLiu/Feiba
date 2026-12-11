import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:feiba/api/tieba_api.dart';
import 'package:feiba/api/tieba_http.dart';

TiebaHttpClient _client(http.Client mock) => TiebaHttpClient(bduss: 'BDUSS_TEST', stoken: 'STOKEN_TEST', client: mock, deviceIds: TiebaDeviceIds.generate());

http.Response _json(Map<String, dynamic> payload) => http.Response(jsonEncode(payload), 200, headers: const <String, String>{'content-type': 'application/json'});

void main() {
  test('addReply posts signed form params to /c/c/post/add', () async {
    final mock = MockClient((request) async {
      expect(request.url.path, '/c/c/post/add');
      expect(request.body, contains('tid=555'));
      expect(request.body, contains('fid=999'));
      expect(request.body, contains('content=hello'));
      expect(request.body, contains('sign='));
      return _json(<String, dynamic>{'error_code': '0'});
    });
    final client = _client(mock);
    addTearDown(client.close);
    await TiebaRemoteDataSource(client).addReply(forumId: '999', forumName: '测试吧', threadId: '555', content: 'hello', tbs: 'tb1');
  });

  test('fetchForumThreads maps frs list with forced forum id', () async {
    final mock = MockClient((request) async {
      expect(request.url.path, '/c/f/frs/page');
      expect(request.body, contains('sort_type=0'));
      return _json(<String, dynamic>{
        'error_code': '0',
        'thread_list': <dynamic>[
          <String, dynamic>{'tid': '111', 'title': '吧内帖', 'forum_id': '999', 'forum_name': '测试吧', 'author': <String, dynamic>{'id': '7', 'name_show': '阿七', 'portrait': 'p7'}, 'content': <dynamic>[<String, dynamic>{'type': '0', 'text': '正文'}], 'agree_num': 3, 'reply_num': 2},
        ],
      });
    });
    final client = _client(mock);
    addTearDown(client.close);
    final snapshot = await TiebaRemoteDataSource(client).fetchForumThreads('测试吧', forumId: '999');
    expect(snapshot.threads.single.forumId, '999');
    expect(snapshot.threads.single.title, '吧内帖');
    expect(snapshot.forums, isEmpty);
  });

  test('searchAll maps forum thread user web endpoints', () async {
    final mock = MockClient((request) async {
      switch (request.url.path) {
        case '/mo/q/search/forum':
          return _json(<String, dynamic>{'forum_list': <dynamic>[<String, dynamic>{'forum_id': '999', 'forum_name': '测试吧', 'forum_desc': '简介'}]});
        case '/mo/q/search/thread':
          return _json(<String, dynamic>{'thread_list': <dynamic>[<String, dynamic>{'tid': '222', 'title': '搜到的帖', 'forum_id': '999', 'forum_name': '测试吧', 'author': <String, dynamic>{'id': '8', 'name_show': '阿八'}}]});
        case '/mo/q/search/user':
          return _json(<String, dynamic>{'user_list': <dynamic>[<String, dynamic>{'user_id': '777', 'user_name': '目标用户', 'portrait': 'p777'}]});
        default:
          return _json(<String, dynamic>{'error_code': '0'});
      }
    });
    final client = _client(mock);
    addTearDown(client.close);
    final result = await TiebaRemoteDataSource(client).searchAll('测试');
    expect(result.forums.single.name, '测试吧');
    expect(result.threads.single.title, '搜到的帖');
    expect(result.users.map((user) => user.name), contains('目标用户'));
  });

  test('fetchLoginInfo maps uid tbs portrait from /c/s/login', () async {
    final mock = MockClient((request) async {
      expect(request.url.path, '/c/s/login');
      expect(request.body, contains('bdusstoken=BDUSS_TEST'));
      return _json(<String, dynamic>{'user': <String, dynamic>{'id': '777', 'name': '七七', 'portrait': 'p777'}, 'anti': <String, dynamic>{'tbs': 'tbxyz'}});
    });
    final client = _client(mock);
    addTearDown(client.close);
    final info = await TiebaRemoteDataSource(client).fetchLoginInfo();
    expect(info?.uid, '777');
    expect(info?.nameShow, '七七');
    expect(info?.tbs, 'tbxyz');
    expect(info?.portrait, 'p777');
  });

  test('fetchLikedForums parses forum_list object shape', () async {
    final mock = MockClient((request) async {
      return _json(<String, dynamic>{'forum_list': <String, dynamic>{'non-gconforum': <dynamic>[<String, dynamic>{'forum_id': '999', 'forum_name': '测试吧'}], 'gconforum': <dynamic>[]}});
    });
    final client = _client(mock);
    addTearDown(client.close);
    final forums = await TiebaRemoteDataSource(client).fetchLikedForums('777');
    expect(forums.single.name, '测试吧');
    expect(forums.single.isFollowing, isTrue);
  });

  test('user mapper reads nested growth level and intro signature', () {
    final user = tiebaUserFromJson(<String, dynamic>{'id': '777', 'name_show': 'Groun-L', 'intro': '签名', 'user_growth': <String, dynamic>{'level_id': '9'}});
    expect(user.level, 9);
    expect(user.signature, '签名');
  });

  test('forum mapper reads slogan description', () {
    final forum = tiebaForumFromJson(<String, dynamic>{'id': '999', 'name': '测试吧', 'slogan': '吧 slogan'});
    expect(forum.description, '吧 slogan');
  });

  test('fetchThreadStore uses New api client version and st params', () async {
    final mock = MockClient((request) async {
      expect(request.url.path, '/c/f/post/threadstore');
      expect(request.body, contains('_client_version=8.2.2'));
      expect(request.body, contains('from=baidu_appstore'));
      expect(request.body, contains('stErrorNums='));
      expect(request.headers['user-agent'], 'bdtb for Android 8.2.2');
      return _json(<String, dynamic>{'thread_list': <dynamic>[]});
    });
    final client = _client(mock);
    addTearDown(client.close);
    await TiebaRemoteDataSource(client).fetchThreadStore('777');
  });

  test('fetchThreadStore maps store_thread items with author and media', () async {
    final mock = MockClient((request) async {
      return _json(<String, dynamic>{'store_thread': <dynamic>[<String, dynamic>{'thread_id': '555', 'title': '收藏帖', 'forum_name': '测试吧', 'author': <String, dynamic>{'lz_uid': '42', 'name_show': '阿四', 'user_portrait': 'p42'}, 'media': <dynamic>[<String, dynamic>{'big_pic': 'https://x/y.jpg'}], 'is_deleted': '0'}]});
    });
    final client = _client(mock);
    addTearDown(client.close);
    final snapshot = await TiebaRemoteDataSource(client).fetchThreadStore('777');
    expect(snapshot.threads.single.id, '555');
    expect(snapshot.threads.single.title, '收藏帖');
    expect(snapshot.threads.single.authorId, '42');
    expect(snapshot.threads.single.images, contains('https://x/y.jpg'));
    expect(snapshot.threads.single.favorited, isTrue);
  });
}
