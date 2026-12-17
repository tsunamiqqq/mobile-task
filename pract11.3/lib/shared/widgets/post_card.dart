import 'package:flutter/material.dart';

import '../../features/posts/data/post_model.dart';

class PostCard extends StatelessWidget {
  final PostModel post;
  final int reaction;
  final String? authorName;
  final bool expanded;
  final VoidCallback? onTap;
  final VoidCallback? onLike;
  final VoidCallback? onDislike;
  final ValueChanged<String>? onTagTap;

  const PostCard({
    super.key,
    required this.post,
    this.reaction = 0,
    this.authorName,
    this.expanded = false,
    this.onTap,
    this.onLike,
    this.onDislike,
    this.onTagTap,
  });

  static const List<Color> _avatarPalette = [
    Color(0xFFE11D48),
    Color(0xFFEA580C),
    Color(0xFFD97706),
    Color(0xFFDB2777),
    Color(0xFF0D9488),
    Color(0xFF9333EA),
    Color(0xFF2563EB),
    Color(0xFF059669),
  ];

  Color _avatarColorFor(int userId) {
    final index = userId.abs() % _avatarPalette.length;
    return _avatarPalette[index];
  }

  String _initialsFor(String label, int userId) {
    final parts =
        label.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.length >= 2) {
      return '${parts.first[0]}${parts[1][0]}'.toUpperCase();
    }
    if (parts.isNotEmpty && !label.startsWith('Автор')) {
      return parts.first.substring(0, parts.first.length >= 2 ? 2 : 1).toUpperCase();
    }
    return 'U${userId % 100}';
  }

  @override
  Widget build(BuildContext context) {
    final resolvedAuthor =
        (authorName != null && authorName!.trim().isNotEmpty)
            ? authorName!.trim()
            : 'Автор #${post.userId}';
    final avatarColor = _avatarColorFor(post.userId);
    final isLiked = reaction == 1;
    final isDisliked = reaction == -1;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      elevation: 0,
      color: Colors.white,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: Color(0xFFF3DFE2)),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 15, 16, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          avatarColor,
                          avatarColor.withValues(alpha: 0.72),
                        ],
                      ),
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      _initialsFor(resolvedAuthor, post.userId),
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                resolvedAuthor,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14,
                                  color: Color(0xFF28161A),
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (post.isLocal) ...[
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFFE4E6),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: const Text(
                                  'Новий',
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFFE11D48),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 1),
                        Text(
                          'Публікація #${post.id}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF8C7278),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF5F3),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.visibility_outlined,
                          size: 14,
                          color: Color(0xFF9F7A82),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${post.views}',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF7B5D64),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                post.title,
                style: TextStyle(
                  fontSize: expanded ? 19 : 16.5,
                  fontWeight: FontWeight.w800,
                  height: 1.3,
                  color: const Color(0xFF241317),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                post.body,
                maxLines: expanded ? null : 3,
                overflow: expanded ? null : TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 14,
                  height: 1.5,
                  color: Color(0xFF4F3B40),
                ),
              ),
              if (post.tags.isNotEmpty) ...[
                const SizedBox(height: 12),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: post.tags.map((tag) {
                    return InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: onTagTap != null ? () => onTagTap!(tag) : null,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFEEF1),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: const Color(0xFFFBCFE8),
                          ),
                        ),
                        child: Text(
                          '#$tag',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFFBE123C),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
              const SizedBox(height: 12),
              const Divider(height: 1, color: Color(0xFFF5E6E8)),
              const SizedBox(height: 8),
              Row(
                children: [
                  _ReactionPill(
                    icon: isLiked
                        ? Icons.favorite_rounded
                        : Icons.favorite_border_rounded,
                    count: post.likes,
                    active: isLiked,
                    activeColor: const Color(0xFFE11D48),
                    activeBg: const Color(0xFFFFE4E6),
                    onTap: onLike,
                  ),
                  const SizedBox(width: 8),
                  _ReactionPill(
                    icon: isDisliked
                        ? Icons.thumb_down_rounded
                        : Icons.thumb_down_outlined,
                    count: post.dislikes,
                    active: isDisliked,
                    activeColor: const Color(0xFF64748B),
                    activeBg: const Color(0xFFF1F5F9),
                    onTap: onDislike,
                  ),
                  const Spacer(),
                  if (!expanded && onTap != null)
                    TextButton.icon(
                      onPressed: onTap,
                      style: TextButton.styleFrom(
                        foregroundColor: const Color(0xFFE11D48),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      icon: const Icon(
                        Icons.chat_bubble_outline_rounded,
                        size: 16,
                      ),
                      label: const Text(
                        'Коментарі',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReactionPill extends StatelessWidget {
  final IconData icon;
  final int count;
  final bool active;
  final Color activeColor;
  final Color activeBg;
  final VoidCallback? onTap;

  const _ReactionPill({
    required this.icon,
    required this.count,
    required this.active,
    required this.activeColor,
    required this.activeBg,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: active ? activeBg : const Color(0xFFFFF6F5),
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 16,
                color: active ? activeColor : const Color(0xFF7D5F66),
              ),
              const SizedBox(width: 5),
              Text(
                '$count',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: active ? activeColor : const Color(0xFF5D444A),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}