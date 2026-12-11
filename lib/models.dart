// Feiba 的核心数据模型（不可变 + copyWith）。
// 字段对照 TiebaLite 的业务概念：吧、主题帖、楼层回复、用户。

class TiebaUser {
  const TiebaUser({
    required this.id,
    required this.name,
    required this.level,
    required this.signature,
    required this.colorSeed,
    this.isFollowing = false,
  });

  final String id;
  final String name;

  /// 贴吧等级（1-18 级展示用，只是演示数值）。
  final int level;
  final String signature;
  final int colorSeed;
  final bool isFollowing;

  TiebaUser copyWith({String? name, bool? isFollowing}) {
    return TiebaUser(
      id: id,
      name: name ?? this.name,
      level: level,
      signature: signature,
      colorSeed: colorSeed,
      isFollowing: isFollowing ?? this.isFollowing,
    );
  }
}

class Forum {
  const Forum({
    required this.id,
    required this.name,
    required this.description,
    required this.memberCount,
    required this.threadCount,
    required this.colorSeed,
    this.isFollowing = false,
  });

  final String id;
  final String name;
  final String description;
  final int memberCount;
  final int threadCount;
  final int colorSeed;
  final bool isFollowing;

  Forum copyWith({int? memberCount, int? threadCount, bool? isFollowing}) {
    return Forum(
      id: id,
      name: name,
      description: description,
      memberCount: memberCount ?? this.memberCount,
      threadCount: threadCount ?? this.threadCount,
      colorSeed: colorSeed,
      isFollowing: isFollowing ?? this.isFollowing,
    );
  }
}

class TiebaReply {
  const TiebaReply({
    required this.id,
    required this.authorId,
    required this.content,
    required this.createdAt,
    required this.likeCount,
    this.liked = false,
  });

  final String id;
  final String authorId;
  final String content;
  final DateTime createdAt;
  final int likeCount;
  final bool liked;

  TiebaReply copyWith({int? likeCount, bool? liked}) {
    return TiebaReply(
      id: id,
      authorId: authorId,
      content: content,
      createdAt: createdAt,
      likeCount: likeCount ?? this.likeCount,
      liked: liked ?? this.liked,
    );
  }
}

class TiebaThread {
  const TiebaThread({
    required this.id,
    required this.forumId,
    required this.authorId,
    required this.title,
    required this.content,
    required this.createdAt,
    required this.likeCount,
    this.liked = false,
    this.favorited = false,
    this.replies = const <TiebaReply>[],
  });

  final String id;
  final String forumId;
  final String authorId;
  final String title;
  final String content;
  final DateTime createdAt;
  final int likeCount;
  final bool liked;
  final bool favorited;
  final List<TiebaReply> replies;

  int get replyCount => replies.length;

  TiebaThread copyWith({
    int? likeCount,
    bool? liked,
    bool? favorited,
    List<TiebaReply>? replies,
  }) {
    return TiebaThread(
      id: id,
      forumId: forumId,
      authorId: authorId,
      title: title,
      content: content,
      createdAt: createdAt,
      likeCount: likeCount ?? this.likeCount,
      liked: liked ?? this.liked,
      favorited: favorited ?? this.favorited,
      replies: replies ?? this.replies,
    );
  }
}

/// 数字紧凑展示：999 -> 999，1500 -> 1.5k，128400 -> 128k。
String formatCount(int value) {
  if (value < 1000) return '$value';
  if (value < 10000) {
    final text = (value / 1000).toStringAsFixed(1);
    return text.endsWith('.0') ? '${text.substring(0, text.length - 2)}k' : '${text}k';
  }
  return '${(value / 1000).round()}k';
}

/// 相对时间展示：刚刚、N分钟前、N小时前、N天前，超过 30 天显示日期。
String relativeTime(DateTime time, {DateTime? now}) {
  final current = now ?? DateTime.now();
  final diff = current.difference(time);
  if (diff.inSeconds < 60) return '刚刚';
  if (diff.inMinutes < 60) return '${diff.inMinutes}分钟前';
  if (diff.inHours < 24) return '${diff.inHours}小时前';
  if (diff.inDays < 30) return '${diff.inDays}天前';
  return '${time.year}-${time.month.toString().padLeft(2, '0')}-${time.day.toString().padLeft(2, '0')}';
}
