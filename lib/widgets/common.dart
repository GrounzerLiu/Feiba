import 'package:flutter/material.dart';
import '../state/app_state.dart';

import '../models.dart';
import '../pages/photo_view_page.dart';
import 'network_image.dart';

/// 用户头像：种子色圆底 + 昵称首字。后续接真实接口时可换成网络头像。
class UserAvatar extends StatelessWidget {
  const UserAvatar({super.key, required this.user, this.radius = 18});

  final TiebaUser user;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final avatarUrl = user.avatarUrl;
    if (avatarUrl != null && avatarUrl.isNotEmpty) {
      final diameter = radius * 2;
      return ClipOval(
        child: SizedBox(
          width: diameter,
          height: diameter,
          child: FeibaNetworkImage(url: avatarUrl, width: diameter, height: diameter, fallback: _fallback()),
        ),
      );
    }
    return _fallback();
  }

  Widget _fallback() {
    final initial = user.name.isEmpty ? '?' : user.name.substring(0, 1);
    return CircleAvatar(
      radius: radius,
      backgroundColor: Color(user.colorSeed),
      child: Text(
        initial,
        style: TextStyle(color: Colors.white, fontSize: radius * 0.95, fontWeight: FontWeight.w600),
      ),
    );
  }
}

/// 吧等级徽章。
class LevelBadge extends StatelessWidget {
  const LevelBadge({super.key, required this.level});

  final int level;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
      decoration: BoxDecoration(color: scheme.primaryContainer, borderRadius: BorderRadius.circular(4)),
      child: Text('Lv.$level', style: TextStyle(fontSize: 11, color: scheme.onPrimaryContainer, fontWeight: FontWeight.w600)),
    );
  }
}

/// 点赞按钮（主题帖与回复共用）。
class LikeButton extends StatelessWidget {
  const LikeButton({super.key, required this.liked, required this.count, required this.onTap});

  final bool liked;
  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return TextButton.icon(
      onPressed: onTap,
      style: TextButton.styleFrom(
        visualDensity: VisualDensity.compact,
        foregroundColor: liked ? scheme.primary : scheme.onSurfaceVariant,
      ),
      icon: Icon(liked ? Icons.favorite : Icons.favorite_border, size: 18),
      label: Text(formatCount(count)),
    );
  }
}

/// 收藏切换按钮。
class FavoriteToggle extends StatelessWidget {
  const FavoriteToggle({super.key, required this.favorited, required this.onTap});

  final bool favorited;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: favorited ? '取消收藏' : '收藏主题帖',
      onPressed: onTap,
      icon: Icon(favorited ? Icons.bookmark : Icons.bookmark_border),
    );
  }
}

/// 分区标题。
class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 6),
      child: Text(text, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.message});

  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 48, color: theme.colorScheme.onSurfaceVariant),
          const SizedBox(height: 12),
          Text(message, textAlign: TextAlign.center, style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
        ],
      ),
    );
  }
}

/// 主题帖卡片：首页、吧内、收藏、用户页共用。
class ThreadCard extends StatelessWidget {
  const ThreadCard({
    super.key,
    required this.thread,
    required this.forum,
    required this.author,
    required this.onTap,
    required this.onLike,
    required this.onFavorite,
  });

  final TiebaThread thread;
  final Forum forum;
  final TiebaUser author;
  final VoidCallback onTap;
  final VoidCallback onLike;
  final VoidCallback onFavorite;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final hideMedia = FeibaScope.of(context).hideMedia;
    return Card(
      margin: const EdgeInsets.fromLTRB(12, 6, 12, 6),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  UserAvatar(user: author, radius: 15),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text('${author.name} · ${relativeTime(thread.createdAt)}', maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(color: Color(forum.colorSeed).withValues(alpha: 0.14), borderRadius: BorderRadius.circular(10)),
                    child: Text(forum.name, style: TextStyle(fontSize: 12, color: Color(forum.colorSeed), fontWeight: FontWeight.w600)),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(thread.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              Text(thread.content, maxLines: 3, overflow: TextOverflow.ellipsis, style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant, height: 1.45)),
              if (!hideMedia && thread.images.isNotEmpty) ...<Widget>[
                const SizedBox(height: 8),
                SizedBox(
                  height: 92,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: thread.images.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (context, index) => GestureDetector(
                      onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => PhotoViewPage(images: thread.images, initialIndex: index))),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: FeibaNetworkImage(url: thread.images[index], width: 140, height: 92),
                      ),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 4),
              Row(
                children: <Widget>[
                  LikeButton(liked: thread.liked, count: thread.likeCount, onTap: onLike),
                  const SizedBox(width: 4),
                  Row(mainAxisSize: MainAxisSize.min, children: <Widget>[const Icon(Icons.chat_bubble_outline, size: 18), const SizedBox(width: 4), Text(formatCount(thread.replyCount), style: TextStyle(color: scheme.onSurfaceVariant))]),
                  const Spacer(),
                  FavoriteToggle(favorited: thread.favorited, onTap: onFavorite),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
