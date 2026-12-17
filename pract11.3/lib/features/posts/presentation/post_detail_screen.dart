import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../shared/widgets/error_view.dart';
import '../../../shared/widgets/offline_banner.dart';
import '../../../shared/widgets/post_card.dart';
import '../../auth/domain/auth_provider.dart';
import '../data/comment_model.dart';
import '../data/post_model.dart';
import '../domain/posts_provider.dart';

class PostDetailScreen extends StatefulWidget {
  final PostModel post;

  const PostDetailScreen({super.key, required this.post});

  @override
  State<PostDetailScreen> createState() => _PostDetailScreenState();
}

class _PostDetailScreenState extends State<PostDetailScreen> {
  final TextEditingController _commentController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<PostsProvider>().loadComments(widget.post);
      }
    });
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _submitComment(PostModel activePost) async {
    final text = _commentController.text.trim();
    if (text.isEmpty) {
      return;
    }

    final user = context.read<AuthProvider>().user;
    if (user == null) {
      return;
    }

    FocusScope.of(context).unfocus();
    final error = await context.read<PostsProvider>().addComment(
          post: activePost,
          userId: user.id,
          body: text,
          username: user.username,
          fullName: user.fullName,
        );

    if (!mounted) {
      return;
    }

    if (error == null) {
      _commentController.clear();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Коментар успішно додано'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final postsProvider = context.watch<PostsProvider>();
    final currentUser = context.watch<AuthProvider>().user;
    final activePost = postsProvider.findPostById(widget.post.id) ?? widget.post;
    final comments = postsProvider.commentsForPost(activePost.id);
    final isLoadingComments = postsProvider.isLoadingComments(activePost.id);
    final commentsError = postsProvider.commentsError(activePost.id);
    final commentsFromCache = postsProvider.areCommentsFromCache(activePost.id);

    final authorName = currentUser != null && activePost.userId == currentUser.id
        ? currentUser.fullName
        : null;

    return Scaffold(
      backgroundColor: const Color(0xFFFFF8F6),
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        title: const Text(
          'Деталі поста',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: Column(
        children: [
          OfflineBanner(
            isOffline: postsProvider.isOffline,
            isSimulated: postsProvider.simulateOffline,
            isFromCache: commentsFromCache,
            onAction: postsProvider.simulateOffline
                ? () async {
                    await postsProvider.toggleSimulateOffline(false);
                    if (mounted) {
                      await postsProvider.loadComments(activePost);
                    }
                  }
                : () => postsProvider.loadComments(activePost),
          ),
          Expanded(
            child: RefreshIndicator(
              color: const Color(0xFFE11D48),
              onRefresh: () => postsProvider.loadComments(activePost),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 740),
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.only(top: 10, bottom: 24),
                    children: [
                      PostCard(
                        post: activePost,
                        authorName: authorName,
                        expanded: true,
                        reaction: postsProvider.reactionForPost(activePost.id),
                        onLike: () => postsProvider.toggleLike(activePost.id),
                        onDislike: () =>
                            postsProvider.toggleDislike(activePost.id),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(18, 14, 18, 8),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.chat_bubble_outline_rounded,
                              size: 18,
                              color: Color(0xFFE11D48),
                            ),
                            const SizedBox(width: 8),
                            const Text(
                              'Коментарі',
                              style: TextStyle(
                                fontSize: 16.5,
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
                                '${comments.length}',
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
                      if (isLoadingComments && comments.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 32),
                          child: Center(child: CircularProgressIndicator()),
                        )
                      else if (commentsError != null && comments.isEmpty)
                        ErrorView(
                          message: commentsError,
                          onRetry: () => postsProvider.loadComments(activePost),
                        )
                      else if (comments.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          child: Card(
                            elevation: 0,
                            color: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                              side: const BorderSide(color: Color(0xFFF3DFE2)),
                            ),
                            child: const Padding(
                              padding: EdgeInsets.all(22),
                              child: Text(
                                'Коментарів ще немає. Залиште перший відгук нижче!',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Color(0xFF7B5D64),
                                ),
                              ),
                            ),
                          ),
                        )
                      else
                        ...comments.map(
                          (comment) {
                            final isCurrentUserComment = currentUser != null &&
                                comment.userId == currentUser.id;
                            final displayComment = isCurrentUserComment
                                ? CommentModel(
                                    id: comment.id,
                                    body: comment.body,
                                    postId: comment.postId,
                                    likes: comment.likes,
                                    userId: comment.userId,
                                    username: currentUser.username,
                                    fullName: currentUser.fullName,
                                  )
                                : comment;
                            return _CommentTile(comment: displayComment);
                          },
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          _CommentComposer(
            controller: _commentController,
            isSubmitting: postsProvider.isSubmittingComment,
            isOffline: postsProvider.isOffline,
            onSubmit: () => _submitComment(activePost),
          ),
        ],
      ),
    );
  }
}

class _CommentTile extends StatelessWidget {
  final CommentModel comment;

  const _CommentTile({required this.comment});

  static const List<Color> _palette = [
    Color(0xFFE11D48),
    Color(0xFFEA580C),
    Color(0xFF0D9488),
    Color(0xFF9333EA),
    Color(0xFF2563EB),
    Color(0xFFD97706),
  ];

  @override
  Widget build(BuildContext context) {
    final color = _palette[comment.userId.abs() % _palette.length];
    final name = comment.displayName;
    final initial = name.isNotEmpty ? name[0].toUpperCase() : 'U';

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Color(0xFFF3DFE2)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: color,
              child: Text(
                initial,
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
                      Expanded(
                        child: Text(
                          name,
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF28161A),
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '@${comment.username}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF9F7A82),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Text(
                    comment.body,
                    style: const TextStyle(
                      fontSize: 14,
                      height: 1.45,
                      color: Color(0xFF4F3B40),
                    ),
                  ),
                  if (comment.likes > 0) ...[
                    const SizedBox(height: 7),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.favorite_rounded,
                          size: 13,
                          color: Color(0xFFE11D48),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${comment.likes}',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF7B5D64),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CommentComposer extends StatelessWidget {
  final TextEditingController controller;
  final bool isSubmitting;
  final bool isOffline;
  final VoidCallback onSubmit;

  const _CommentComposer({
    required this.controller,
    required this.isSubmitting,
    required this.isOffline,
    required this.onSubmit,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          top: BorderSide(color: Color(0xFFF3DFE2)),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 740),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: controller,
                      enabled: !isSubmitting && !isOffline,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => onSubmit(),
                      decoration: InputDecoration(
                        hintText: isOffline
                            ? 'Коментування недоступне в офлайн-режимі'
                            : 'Написати коментар...',
                        filled: true,
                        fillColor: const Color(0xFFFFF8F6),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 15,
                          vertical: 11,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: const BorderSide(color: Color(0xFFF3DFE2)),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: const BorderSide(color: Color(0xFFF3DFE2)),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  FilledButton(
                    onPressed: (isSubmitting || isOffline) ? null : onSubmit,
                    style: FilledButton.styleFrom(
                      shape: const CircleBorder(),
                      padding: const EdgeInsets.all(13),
                    ),
                    child: isSubmitting
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.send_rounded, size: 19),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}