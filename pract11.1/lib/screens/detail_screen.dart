import 'package:flutter/material.dart';

import '../models/author.dart';
import '../models/comment.dart';
import '../models/post.dart';
import '../services/api_service.dart';
import '../widgets/comment_form_dialog.dart';
import '../widgets/error_widget.dart';
import '../widgets/rich_body_text.dart';
import 'create_edit_screen.dart';

class DetailScreenResult {
  final Post? updatedPost;
  final bool deleted;
  final int deletedCommentsCount;
  final int? switchedUserId;

  const DetailScreenResult({
    this.updatedPost,
    this.deleted = false,
    this.deletedCommentsCount = 0,
    this.switchedUserId,
  });
}

class DetailScreen extends StatefulWidget {
  final Post initialPost;
  final ApiService apiService;
  final List<Author> authors;
  final int currentUserId;

  const DetailScreen({
    super.key,
    required this.initialPost,
    required this.apiService,
    required this.authors,
    required this.currentUserId,
  });

  @override
  State<DetailScreen> createState() => _DetailScreenState();
}

class _DetailScreenState extends State<DetailScreen> {
  late Future<PostDetailsBundle> _detailsFuture;
  late Post _currentPost;
  late int _activeUserId;
  Author? _author;
  List<Comment> _comments = [];
  bool _hasLoadedOnce = false;
  bool _isMutating = false;

  @override
  void initState() {
    super.initState();
    _currentPost = widget.initialPost;
    _activeUserId = widget.currentUserId;
    _detailsFuture = _fetchBundle();
  }

  Future<PostDetailsBundle> _fetchBundle() async {
    final bundle = await widget.apiService.getPostDetails(_currentPost);
    _currentPost = _hasLoadedOnce ? _currentPost : bundle.post;
    _author = bundle.author;
    _comments = List<Comment>.from(bundle.comments);
    _hasLoadedOnce = true;
    return PostDetailsBundle(
      post: _currentPost,
      author: _author,
      comments: _comments,
    );
  }

  void _retry() {
    setState(() {
      _hasLoadedOnce = false;
      _detailsFuture = _fetchBundle();
    });
  }

  void _showMessage(String text, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(text),
        backgroundColor: isError ? Theme.of(context).colorScheme.error : null,
      ),
    );
  }

  bool get _isAuthor => _activeUserId == _currentPost.userId;

  Future<void> _editPost() async {
    if (!_isAuthor) {
      _showMessage(
        'Редагувати пост може лише його автор (Автор #${_currentPost.userId}).',
        isError: true,
      );
      return;
    }

    final updated = await Navigator.of(context).push<Post>(
      MaterialPageRoute(
        builder: (_) => CreateEditScreen(
          apiService: widget.apiService,
          authors: widget.authors,
          currentUserId: _activeUserId,
          existingPost: _currentPost,
        ),
      ),
    );
    if (updated == null || !mounted) return;

    setState(() {
      _currentPost = updated;
    });
    _showMessage('Пост #${updated.id} оновлено.');
  }

  void _switchToPostAuthor() {
    setState(() {
      _activeUserId = _currentPost.userId;
    });
    _showMessage('Активний автор змінений на #${_currentPost.userId}.');
  }

  Future<void> _deletePost() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Видалити пост?'),
        content: Text(
          'Пост #${_currentPost.id} та ${_comments.length} повʼязаних коментарів будуть видалені каскадно.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Скасувати'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Theme.of(context).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Видалити'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    setState(() => _isMutating = true);
    try {
      final deletedComments = await widget.apiService.deletePostWithComments(
        _currentPost.id,
        knownComments: _comments,
      );
      if (!mounted) return;
      Navigator.of(context).pop(
        DetailScreenResult(
          deleted: true,
          deletedCommentsCount: deletedComments,
          switchedUserId:
              _activeUserId != widget.currentUserId ? _activeUserId : null,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isMutating = false);
      _showMessage(e.toString(), isError: true);
    }
  }

  Future<void> _addComment() async {
    final draft = await showDialog<Comment>(
      context: context,
      builder: (_) => CommentFormDialog(postId: _currentPost.id),
    );
    if (draft == null) return;

    try {
      final created = await widget.apiService.createComment(draft);
      if (!mounted) return;
      setState(() {
        _comments = [created, ..._comments];
      });
      _showMessage('Коментар додано.');
    } catch (e) {
      if (!mounted) return;
      _showMessage(e.toString(), isError: true);
    }
  }

  void _popWithResult() {
    Navigator.of(context).pop(
      DetailScreenResult(
        updatedPost: _currentPost,
        switchedUserId:
            _activeUserId != widget.currentUserId ? _activeUserId : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          _popWithResult();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text('Пост #${_currentPost.id}'),
          actions: [
            if (_hasLoadedOnce && !_isMutating) ...[
              IconButton(
                tooltip: _isAuthor
                    ? 'Редагувати пост'
                    : 'Редагування доступне автору #${_currentPost.userId}',
                icon: const Icon(Icons.edit_outlined),
                onPressed: _editPost,
              ),
              IconButton(
                tooltip: 'Видалити пост і коментарі',
                icon: Icon(Icons.delete_outline, color: colorScheme.error),
                onPressed: _deletePost,
              ),
            ],
          ],
        ),
        body: _isMutating
            ? const Center(child: CircularProgressIndicator())
            : FutureBuilder<PostDetailsBundle>(
                future: _detailsFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting &&
                      !_hasLoadedOnce) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (snapshot.hasError && !_hasLoadedOnce) {
                    return AppErrorWidget(
                      message: snapshot.error.toString(),
                      onRetry: _retry,
                    );
                  }

                  return ListView(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 88),
                    children: [
                      if (!_isAuthor)
                        Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: colorScheme.secondaryContainer,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Ви переглядаєте як Автор #$_activeUserId. Редагування доступне автору #${_currentPost.userId}.',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: colorScheme.onSecondaryContainer,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              TextButton(
                                onPressed: _switchToPostAuthor,
                                child: const Text('Увійти як автор'),
                              ),
                            ],
                          ),
                        ),
                      Text(
                        _currentPost.title,
                        style: Theme.of(context)
                            .textTheme
                            .headlineSmall
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 14),
                      if (_author != null)
                        Card(
                          elevation: 0,
                          color: colorScheme.primaryContainer
                              .withValues(alpha: 0.4),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: colorScheme.primary,
                              foregroundColor: colorScheme.onPrimary,
                              child: Text(
                                _author!.name.isNotEmpty
                                    ? _author!.name[0].toUpperCase()
                                    : '?',
                              ),
                            ),
                            title: Text(
                              '${_author!.name} (@${_author!.username})',
                              style:
                                  const TextStyle(fontWeight: FontWeight.w600),
                            ),
                            subtitle: Text(
                              '${_author!.email} | ${_author!.companyName}, ${_author!.city}',
                            ),
                          ),
                        )
                      else
                        Chip(
                          avatar: const Icon(Icons.person_outline, size: 18),
                          label: Text('Автор #${_currentPost.userId}'),
                        ),
                      const SizedBox(height: 16),
                      Card(
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                          side: BorderSide(color: colorScheme.outlineVariant),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: RichBodyText(text: _currentPost.body),
                        ),
                      ),
                      const SizedBox(height: 24),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Коментарі (${_comments.length})',
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(fontWeight: FontWeight.bold),
                          ),
                          FilledButton.tonalIcon(
                            onPressed: _addComment,
                            icon: const Icon(Icons.add_comment_outlined, size: 18),
                            label: const Text('Додати коментар'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      if (_comments.isEmpty)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: colorScheme.surfaceContainerHighest
                                .withValues(alpha: 0.4),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Text('Коментарів ще немає.'),
                        )
                      else
                        for (final comment in _comments) ...[
                          Card(
                            elevation: 0,
                            margin: const EdgeInsets.only(bottom: 10),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                              side: BorderSide(
                                color: colorScheme.outlineVariant,
                              ),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    comment.name,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    comment.email,
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall
                                        ?.copyWith(
                                          color: colorScheme.primary,
                                        ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(comment.body),
                                ],
                              ),
                            ),
                          ),
                        ],
                    ],
                  );
                },
              ),
      ),
    );
  }
}