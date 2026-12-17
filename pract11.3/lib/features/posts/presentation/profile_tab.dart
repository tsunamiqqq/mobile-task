import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../shared/widgets/error_view.dart';
import '../../../shared/widgets/post_card.dart';
import '../../auth/data/user_model.dart';
import '../../auth/domain/auth_provider.dart';
import '../data/post_model.dart';
import '../domain/posts_provider.dart';

class ProfileTab extends StatefulWidget {
  final ValueChanged<PostModel> onOpenPost;
  final ValueChanged<String> onTagSelected;

  const ProfileTab({
    super.key,
    required this.onOpenPost,
    required this.onTagSelected,
  });

  @override
  State<ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends State<ProfileTab> {
  int? _loadedForUserId;
  bool _isRefreshingToken = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final user = context.read<AuthProvider>().user;
    if (user != null && _loadedForUserId != user.id) {
      _loadedForUserId = user.id;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          context.read<PostsProvider>().loadUserPosts(user.id);
        }
      });
    }
  }

  Future<void> _handleRefreshToken() async {
    setState(() => _isRefreshingToken = true);
    final error = await context.read<AuthProvider>().refreshToken();
    if (!mounted) {
      return;
    }
    setState(() => _isRefreshingToken = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          error ?? 'Токен сесії успішно оновлено через /auth/refresh',
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _confirmLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Вийти з акаунта?'),
          content: const Text(
            'Токени авторизації та локальний кеш будуть очищені.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Скасувати'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Вийти'),
            ),
          ],
        );
      },
    );

    if (confirmed == true && mounted) {
      context.read<PostsProvider>().reset();
      await context.read<AuthProvider>().logout();
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final postsProvider = context.watch<PostsProvider>();
    final user = authProvider.user;

    if (user == null) {
      return const Center(child: CircularProgressIndicator());
    }

    final userPosts = postsProvider.userPosts;
    final totalLikes = userPosts.fold<int>(0, (sum, p) => sum + p.likes);
    final totalViews = userPosts.fold<int>(0, (sum, p) => sum + p.views);

    return RefreshIndicator(
      color: const Color(0xFFE11D48),
      onRefresh: () => postsProvider.loadUserPosts(user.id),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 740),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.only(bottom: 96),
            children: [
              _ProfileHeaderCard(
                user: user,
                postsCount: userPosts.length,
                totalLikes: totalLikes,
                totalViews: totalViews,
                isRefreshingToken: _isRefreshingToken,
                onRefreshToken: _handleRefreshToken,
                onLogout: _confirmLogout,
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 6),
                child: Row(
                  children: [
                    const Text(
                      'Мої публікації',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF28161A),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFE4E6),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '${userPosts.length}',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFFBE123C),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (postsProvider.isLoadingUserPosts && userPosts.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 36),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (postsProvider.userPostsError != null &&
                  userPosts.isEmpty)
                ErrorView(
                  message: postsProvider.userPostsError!,
                  onRetry: () => postsProvider.loadUserPosts(user.id),
                )
              else if (userPosts.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Card(
                    elevation: 0,
                    color: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                      side: const BorderSide(color: Color(0xFFF3DFE2)),
                    ),
                    child: const Padding(
                      padding: EdgeInsets.all(24),
                      child: Column(
                        children: [
                          Icon(
                            Icons.edit_note_rounded,
                            size: 40,
                            color: Color(0xFFE11D48),
                          ),
                          SizedBox(height: 8),
                          Text(
                            'У вас ще немає публікацій',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Натисніть кнопку "+" щоб створити перший пост',
                            style: TextStyle(
                              fontSize: 13,
                              color: Color(0xFF7B5D64),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              else
                ...userPosts.map(
                  (post) => PostCard(
                    post: post,
                    authorName: user.fullName,
                    reaction: postsProvider.reactionForPost(post.id),
                    onTap: () => widget.onOpenPost(post),
                    onLike: () => postsProvider.toggleLike(post.id),
                    onDislike: () => postsProvider.toggleDislike(post.id),
                    onTagTap: widget.onTagSelected,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfileHeaderCard extends StatelessWidget {
  final UserModel user;
  final int postsCount;
  final int totalLikes;
  final int totalViews;
  final bool isRefreshingToken;
  final VoidCallback onRefreshToken;
  final VoidCallback onLogout;

  const _ProfileHeaderCard({
    required this.user,
    required this.postsCount,
    required this.totalLikes,
    required this.totalViews,
    required this.isRefreshingToken,
    required this.onRefreshToken,
    required this.onLogout,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(14, 14, 14, 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFF3DFE2)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.bottomCenter,
            children: [
              Container(
                height: 126,
                width: double.infinity,
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color(0xFFE11D48),
                      Color(0xFFF43F5E),
                      Color(0xFFFB923C),
                    ],
                  ),
                ),
                child: Align(
                  alignment: Alignment.topRight,
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        'ID #${user.id}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                bottom: -44,
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                  child: _UserAvatar(user: user),
                ),
              ),
            ],
          ),
          const SizedBox(height: 52),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              children: [
                Text(
                  user.fullName,
                  style: const TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF28161A),
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 3),
                Text(
                  '@${user.username}',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFFE11D48),
                  ),
                ),
                if (user.email.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    user.email,
                    style: const TextStyle(
                      fontSize: 13,
                      color: Color(0xFF7B5D64),
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 14,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF8F6),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFF6E2E5)),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: _StatCounter(
                          label: 'Пости',
                          value: '$postsCount',
                        ),
                      ),
                      Container(
                        width: 1,
                        height: 30,
                        color: const Color(0xFFF0D5DA),
                      ),
                      Expanded(
                        child: _StatCounter(
                          label: 'Вподобання',
                          value: '$totalLikes',
                        ),
                      ),
                      Container(
                        width: 1,
                        height: 30,
                        color: const Color(0xFFF0D5DA),
                      ),
                      Expanded(
                        child: _StatCounter(
                          label: 'Перегляди',
                          value: '$totalViews',
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: isRefreshingToken ? null : onRefreshToken,
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 11),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: isRefreshingToken
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.key_rounded, size: 18),
                        label: const Text('Оновити токен'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton.tonalIcon(
                        onPressed: onLogout,
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 11),
                          backgroundColor: const Color(0xFFFFE4E6),
                          foregroundColor: const Color(0xFFBE123C),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: const Icon(Icons.logout_rounded, size: 18),
                        label: const Text('Вийти'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _UserAvatar extends StatelessWidget {
  final UserModel user;

  const _UserAvatar({required this.user});

  @override
  Widget build(BuildContext context) {
    if (user.image.isNotEmpty) {
      return ClipOval(
        child: Image.network(
          user.image,
          width: 82,
          height: 82,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => _fallbackAvatar(),
        ),
      );
    }
    return _fallbackAvatar();
  }

  Widget _fallbackAvatar() {
    return Container(
      width: 82,
      height: 82,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFFE11D48), Color(0xFFFB923C)],
        ),
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: Text(
        user.initials,
        style: const TextStyle(
          fontSize: 28,
          fontWeight: FontWeight.w800,
          color: Colors.white,
        ),
      ),
    );
  }
}

class _StatCounter extends StatelessWidget {
  final String label;
  final String value;

  const _StatCounter({
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: Color(0xFFE11D48),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: Color(0xFF7B5D64),
          ),
        ),
      ],
    );
  }
}