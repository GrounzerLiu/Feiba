import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:feiba/api/signing.dart';
import 'package:feiba/api/tieba_api.dart';
import 'package:feiba/api/tieba_http.dart';

Map<String, dynamic> _authorJson(String id, String name) => <String, dynamic>{'id': id, 'name_show': name, 'portrait': 'p$id', 'level': 3};

void main() {
  test('signTiebaParams sorts pairs and appends md5 sign', () {
    final signed = signTiebaParams(<String, String>{'b': '2', 'a': '1', '_client_version': '12.52.1.0'});
    const sorted = '_client_version=12.52.1.0a=1b=2';
    final expected = md5.convert(utf8.encode('$sorted$tiebaSignSecret')).toString();
    expect(signed['sign'], expected);
    expect(signed['a'], '1');
    expect(signed['_client_version'], '12.52.1.0');
  });

  test('personalized mapping parses thread forum author and images', () async {
    final mock = MockClient((request) async {
      expect(request.url.path, '/c/f/excellent/personalized');
      expect(request.body, contains('sign='));
      expect(request.body, contains('_client_version=8.0.8.0'));
      expect(request.body, contains('BDUSS=BDUSS_TEST'));
      final payload = <String, dynamic>{
        'error_code': '0',
        'thread_list': <dynamic>[
          <String, dynamic>{
            'tid': '12345',
            'title': '测试主题',
            'forum_id': '999',
            'forum_name': '测试吧',
            'author': _authorJson('777', '张三'),
            'content': <dynamic>[
              <String, dynamic>{'type': '0', 'text': '正文'},
              <String, dynamic>{'type': '3', 'c': 'https://example.com/a.jpg'},
            ],
            'agree_num': 42,
            'reply_num': 9,
          },
        ],
      };
      return http.Response(jsonEncode(payload), 200, headers: const <String, String>{'content-type': 'application/json'});
    });
    final client = TiebaHttpClient(bduss: 'BDUSS_TEST', stoken: 'STOKEN_TEST', client: mock, deviceIds: TiebaDeviceIds.generate());
    addTearDown(client.close);
    final snapshot = await TiebaRemoteDataSource(client).fetchPersonalized();
    expect(snapshot.threads, hasLength(1));
    final thread = snapshot.threads.single;
    expect(thread.id, '12345');
    expect(thread.forumId, '999');
    expect(thread.authorId, '777');
    expect(thread.title, '测试主题');
    expect(thread.images, contains('https://example.com/a.jpg'));
    expect(thread.replyCount, 9);
    expect(snapshot.users.single.avatarUrl, 'http://tb.himg.baidu.com/sys/portrait/item/p777');
    expect(snapshot.forums.single.name, '测试吧');
  });

  test('pb page mapping parses replies and sub replies', () async {
    final mock = MockClient((request) async {
      expect(request.url.path, '/c/f/pb/page');
      expect(request.body, contains('kz=555'));
      final payload = <String, dynamic>{
        'error_code': '0',
        'forum': <String, dynamic>{'forum_id': '999', 'forum_name': '测试吧'},
        'thread': <String, dynamic>{'title': '主题标题'},
        'post_list': <dynamic>[
          <String, dynamic>{'id': 'p1', 'author': _authorJson('1', '楼主'), 'content': '主帖内容', 'time': 1700000000, 'agree': <String, dynamic>{'agree_num': 5}},
          <String, dynamic>{
            'id': 'p2',
            'author': _authorJson('2', '路人'),
            'content': <dynamic>[<String, dynamic>{'type': '0', 'text': '回复内容'}],
            'time': 1700000100,
            'agree': <String, dynamic>{'agree_num': 2},
            'sub_post_list': <String, dynamic>{
              'sub_post_list': <dynamic>[
                <String, dynamic>{'id': 's1', 'author': _authorJson('3', '子楼'), 'content': '子回复', 'time': 1700000200},
              ],
            },
          },
        ],
      };
      return http.Response(jsonEncode(payload), 200, headers: const <String, String>{'content-type': 'application/json'});
    });
    final client = TiebaHttpClient(bduss: 'BDUSS_TEST', client: mock, deviceIds: TiebaDeviceIds.generate());
    addTearDown(client.close);
    final result = await TiebaRemoteDataSource(client).fetchThreadPage('555');
    expect(result.thread.title, '主题标题');
    expect(result.thread.content, '主帖内容');
    expect(result.thread.likeCount, 5);
    expect(result.thread.replies, hasLength(1));
    expect(result.thread.replies.single.content, '回复内容');
    expect(result.thread.replies.single.subReplies.single.content, '子回复');
    expect(result.forum?.name, '测试吧');
  });
}
