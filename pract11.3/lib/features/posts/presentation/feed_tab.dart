import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../shared/widgets/error_view.dart';
import '../../../shared/widgets/post_card.dart';
import '../../auth/domain/auth_provider.dart';
import '../data/post_model.dart';
import '../domain/posts_provider.dart';

class FeedTab extends StatefulWidget {
  final ValueChanged<PostModel> onOpenPost;
  final ValueChanged<String> onTagSelected;

  const FeedTab({
    super.key,
    required this.onOpenPost,
    required this.onTagSelected,
  });

  @override
  State<FeedTab> createState() => _FeedTabState();
}

class _FeedTabState extends State<FeedTab> {
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  void _onScroll() {
    if (!_scrollController.hasClients) {
      return;
    }
    final position = _scrollController.position;
    if (position.pixels >= position.maxScrollExtent - 280) {
      context.read<PostsProvider>().loadMorePosts();
    }
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final postsProvider = context.watch<PostsProvider>();
    final currentUser = context.watch<AuthProvider>().user;

    if (postsProvider.isLoadingFeed && postsProvider.posts.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    if (postsProvider.feedError != null && postsProvider.posts.isEmpty) {
      return ErrorView(
        message: postsProvider.feedError!,
        onRetry: () => postsProvider.loadFeed(refresh: true),
      );
    }

    if (postsProvider.posts.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.article_outlined,
              size: 48,
              color: Color(0xFFBE123C),
            ),
            const SizedBox(height: 12),
            const Text(
              'Стрічка поки порожня',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 12),
            FilledButton.tonal(
              onPressed: () => postsProvider.loadFeed(refresh: true),
              child: const Text('Оновити стрічку'),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      color: const Color(0xFFE11D48),
      onRefresh: () => postsProvider.loadFeed(refresh: true),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 740),
          child: ListView.builder(
            controller: _scrollController,
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.only(top: 10, bottom: 96),
            itemCount: postsProvider.posts.length + 1,
            itemBuilder: (context, index) {
              if (index == postsProvider.posts.length) {
                return _FeedFooter(postsProvider: postsProvider);
              }

              final post = postsProvider.posts[index];
              final authorName =
                  currentUser != null && post.userId == currentUser.id
                      ? currentUser.fullName
                      : null;

              return PostCard(
                post: post,
                authorName: authorName,
                reaction: postsProvider.reactionForPost(post.id),
                onTap: () => widget.onOpenPost(post),
                onLike: () => postsProvider.toggleLike(post.id),
                onDislike: () => postsProvider.toggleDislike(post.id),
                onTagTap: widget.onTagSelected,
              );
            },
          ),
        ),
      ),
    );
  }
}

class _FeedFooter extends StatelessWidget {
  final PostsProvider postsProvider;

  const _FeedFooter({required this.postsProvider});

  @override
  Widget build(BuildContext context) {
    if (postsProvider.isLoadingMore) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 22),
        child: Center(
          child: SizedBox(
            width: 26,
            height: 26,
            child: CircularProgressIndicator(strokeWidth: 2.6),
          ),
        ),
      );
    }

    if (postsProvider.hasMore) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Center(
          child: OutlinedButton.icon(
            onPressed: () => postsProvider.loadMorePosts(),
            icon: const Icon(Icons.expand_more_rounded),
            label: Text(
              'Завантажити ще (${postsProvider.posts.length} з ${postsProvider.totalPosts})',
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 18),
      child: Center(
        child: Text(
          postsProvider.isFromCache
              ? 'Показано всі збережені в кеші пости (${postsProvider.posts.length})'
              : 'Ви переглянули всі доступні пости',
          style: const TextStyle(
            fontSize: 12.5,
            color: Color(0xFF8C7278),
          ),
        ),
      ),
    );
  }
}