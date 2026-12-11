// Feiba 的核心数据模型（不可变 + copyWith）。
// 字段对照 TiebaLite 的业务概念：吧、主题帖、楼层回复、用户；远程字段（头像、图片、总数）为可选项，种子数据不填。

class GoodClassify {
  const GoodClassify({required this.id, required this.name});

  final String id;
  final String name;
}

class TiebaUser {
  const TiebaUser({
    required this.id,
    required this.name,
    required this.level,
    required this.signature,
    required this.colorSeed,
    this.isFollowing = false,
    this.avatarUrl,
    this.portrait,
    this.followingCount = 0,
    this.fansCount = 0,
    this.postCount = 0,
    this.hasConcerned = 0,
  });

  final String id;
  final String name;

  /// 贴吧等级（1-18 级展示用，只是演示数值）。
  final int level;
  final String signature;
  final int colorSeed;
  final bool isFollowing;

  /// 远程头像 URL（本地种子数据为空）。
  final String? avatarUrl;

  /// 贴吧 portrait 哈希（远程关注用户时需要）。
  final String? portrait;

  /// 关注数（官方 profile concern_num，我的页统计用）。
  final int followingCount;

  /// 粉丝数（官方 profile fans_num，我的页统计用）。
  final int fansCount;

  /// 回贴数（官方 profile post_num，我的页统计用）。
  final int postCount;

  /// 关注关系：0 无、1 已关注、2 互相关注（关注列表互关筛选）。
  final int hasConcerned;

  TiebaUser copyWith({String? name, bool? isFollowing, String? avatarUrl, String? portrait, int? followingCount, int? fansCount, int? postCount, int? hasConcerned}) {
    return TiebaUser(
      id: id,
      name: name ?? this.name,
      level: level,
      signature: signature,
      colorSeed: colorSeed,
      isFollowing: isFollowing ?? this.isFollowing,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      portrait: portrait ?? this.portrait,
      followingCount: followingCount ?? this.followingCount,
      fansCount: fansCount ?? this.fansCount,
      postCount: postCount ?? this.postCount,
      hasConcerned: hasConcerned ?? this.hasConcerned,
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
    this.avatarUrl,
    this.levelId = 0,
    this.isSigned = false,
    this.hotNum = 0,
  });

  final String id;
  final String name;
  final String description;
  final int memberCount;
  final int threadCount;
  final int colorSeed;
  final bool isFollowing;
  final String? avatarUrl;

  /// 吧等级（liked 列表的 level_id，首页等级徽章用）。
  final int levelId;

  /// 今日是否已签到（首页等级徽章的勾）。
  final bool isSigned;

  /// 首页热度（ForumGuideBean.LikeForum.hot_num）。
  final int hotNum;

  Forum copyWith({int? memberCount, int? threadCount, bool? isFollowing, String? avatarUrl, int? levelId, bool? isSigned, int? hotNum}) {
    return Forum(
      id: id,
      name: name,
      description: description,
      memberCount: memberCount ?? this.memberCount,
      threadCount: threadCount ?? this.threadCount,
      colorSeed: colorSeed,
      isFollowing: isFollowing ?? this.isFollowing,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      levelId: levelId ?? this.levelId,
      isSigned: isSigned ?? this.isSigned,
      hotNum: hotNum ?? this.hotNum,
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
    this.images = const <String>[],
    this.subReplies = const <TiebaReply>[],
  });

  final String id;
  final String authorId;
  final String content;
  final DateTime createdAt;
  final int likeCount;
  final bool liked;
  final List<String> images;
  final List<TiebaReply> subReplies;

  TiebaReply copyWith({int? likeCount, bool? liked, List<String>? images, List<TiebaReply>? subReplies}) {
    return TiebaReply(
      id: id,
      authorId: authorId,
      content: content,
      createdAt: createdAt,
      likeCount: likeCount ?? this.likeCount,
      liked: liked ?? this.liked,
      images: images ?? this.images,
      subReplies: subReplies ?? this.subReplies,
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
    this.images = const <String>[],
    this.totalReplyCount,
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
  final List<String> images;

  /// 远程列表只返回总数、没有楼层明细时使用；为空时用 replies.length。
  final int? totalReplyCount;

  int get replyCount => totalReplyCount ?? replies.length;

  TiebaThread copyWith({
    String? authorId,
    int? likeCount,
    bool? liked,
    bool? favorited,
    List<TiebaReply>? replies,
    List<String>? images,
    int? totalReplyCount,
  }) {
    return TiebaThread(
      id: id,
      forumId: forumId,
      authorId: authorId ?? this.authorId,
      title: title,
      content: content,
      createdAt: createdAt,
      likeCount: likeCount ?? this.likeCount,
      liked: liked ?? this.liked,
      favorited: favorited ?? this.favorited,
      replies: replies ?? this.replies,
      images: images ?? this.images,
      totalReplyCount: totalReplyCount ?? this.totalReplyCount,
    );
  }
}

enum NotificationKind { reply, at, agree, system }

class NotificationItem {
  const NotificationItem({
    required this.id,
    required this.kind,
    required this.title,
    required this.content,
    required this.createdAt,
    this.fromUserId,
    this.threadId,
    this.read = false,
  });

  final String id;
  final NotificationKind kind;
  final String title;
  final String content;
  final DateTime createdAt;
  final String? fromUserId;
  final String? threadId;
  final bool read;

  NotificationItem copyWith({bool? read}) {
    return NotificationItem(
      id: id,
      kind: kind,
      title: title,
      content: content,
      createdAt: createdAt,
      fromUserId: fromUserId,
      threadId: threadId,
      read: read ?? this.read,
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
