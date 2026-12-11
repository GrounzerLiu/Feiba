import 'package:flutter_test/flutter_test.dart';

import 'package:feiba/models.dart';

void main() {
  group('formatCount', () {
    test('keeps small numbers as is', () {
      expect(formatCount(0), '0');
      expect(formatCount(999), '999');
    });

    test('compact decimal thousands', () {
      expect(formatCount(1500), '1.5k');
      expect(formatCount(2000), '2k');
    });

    test('rounds large numbers to k', () {
      expect(formatCount(128400), '128k');
    });
  });

  group('relativeTime', () {
    final now = DateTime(2026, 12, 11, 12, 0);

    test('just now and minutes', () {
      expect(relativeTime(now.subtract(const Duration(seconds: 10)), now: now), '刚刚');
      expect(relativeTime(now.subtract(const Duration(minutes: 5)), now: now), '5分钟前');
    });

    test('hours and days', () {
      expect(relativeTime(now.subtract(const Duration(hours: 3)), now: now), '3小时前');
      expect(relativeTime(now.subtract(const Duration(days: 2)), now: now), '2天前');
    });

    test('falls back to date after 30 days', () {
      expect(relativeTime(DateTime(2026, 10, 1), now: now), '2026-10-01');
    });
  });

  test('copyWith preserves untouched fields', () {
    final thread = TiebaThread(
      id: 't1',
      forumId: 'f1',
      authorId: 'u1',
      title: '标题',
      content: '内容',
      likeCount: 3,
      createdAt: DateTime(2026, 12, 11),
    );
    expect(thread.copyWith(liked: true).likeCount, 3);
  });

  test('remote optional fields default empty and copy through', () {
    final user = TiebaUser(id: 'u9', name: '远程', level: 1, signature: '', colorSeed: 1, avatarUrl: 'https://e.com/a.png', portrait: 'ph');
    expect(user.copyWith(name: '新名').avatarUrl, 'https://e.com/a.png');
    final thread = TiebaThread(
      id: 't9',
      forumId: 'f9',
      authorId: 'u9',
      title: 't',
      content: 'c',
      createdAt: DateTime(2026, 12, 11),
      likeCount: 0,
      images: const <String>['https://e.com/1.jpg'],
      totalReplyCount: 12,
    );
    expect(thread.replyCount, 12);
    expect(thread.copyWith(liked: true).images.single, 'https://e.com/1.jpg');
    final reply = TiebaReply(id: 'r1', authorId: 'u9', content: 'x', createdAt: DateTime(2026, 12, 11), likeCount: 0);
    expect(reply.subReplies, isEmpty);
    expect(reply.images, isEmpty);
  });
}
