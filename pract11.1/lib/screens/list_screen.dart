import 'package:flutter/material.dart';

import '../constants/api_constants.dart';
import '../models/author.dart';
import '../models/post.dart';
import '../services/api_service.dart';
import '../widgets/error_widget.dart';
import '../widgets/item_card.dart';
import 'create_edit_screen.dart';
import 'detail_screen.dart';

class ListScreen extends StatefulWidget {
  final ApiService apiService;

  const ListScreen({super.key, required this.apiService});

  @override
  State<ListScreen> createState() => _ListScreenState();
}

class _ListScreenState extends State<ListScreen> {
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();

  late Future<List<Post>> _initialFuture;
  List<Post> _posts = [];
  List<Author> _authors = [];
  Map<int, String> _authorNames = {};

  int _currentUserId = ApiConstants.defaultAuthorId;
  int? _filterUserId;
  int _loadedFromServer = 0;
  bool _hasMore = true;
  bool _isLoadingMore = false;
  bool _hasLoadedInitial = false;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    _initialFuture = _loadInitialData();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<List<Post>> _loadInitialData() async {
    final results = await Future.wait([
      widget.apiService.getPosts(
        start: 0,
        limit: ApiConstants.pageSize,
        userId: _filterUserId,
      ),
      if (_authors.isEmpty)
        widget.apiService.getUsers().catchError((_) => <Author>[])
      else
        Future.value(_authors),
    ]);

    final fetchedPosts = results[0] as List<Post>;
    final fetchedAuthors = results[1] as List<Author>;

    if (mounted) {
      setState(() {
        _posts = List<Post>.from(fetchedPosts);
        _authors = fetchedAuthors;
        _authorNames = {for (final a in fetchedAuthors) a.id: a.name};
        _loadedFromServer = fetchedPosts.length;
        _hasMore = fetchedPosts.length == ApiConstants.pageSize;
        _hasLoadedInitial = true;
      });
    }
    return fetchedPosts;
  }

  Future<void> _refresh() async {
    try {
      final fresh = await widget.apiService.getPosts(
        start: 0,
        limit: ApiConstants.pageSize,
        userId: _filterUserId,
      );
      if (!mounted) return;
      setState(() {
        _posts = List<Post>.from(fresh);
        _loadedFromServer = fresh.length;
        _hasMore = fresh.length == ApiConstants.pageSize;
        _hasLoadedInitial = true;
      });
    } catch (e) {
      if (!mounted) return;
      _showMessage(e.toString(), isError: true);
    }
  }

  void _retryInitial() {
    setState(() {
      _hasLoadedInitial = false;
      _initialFuture = _loadInitialData();
    });
  }

  void _onScroll() {
    if (!_hasMore || _isLoadingMore || !_hasLoadedInitial) return;
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      _loadMore();
    }
  }

  Future<void> _loadMore() async {
    setState(() => _isLoadingMore = true);
    try {
      final nextBatch = await widget.apiService.getPosts(
        start: _loadedFromServer,
        limit: ApiConstants.pageSize,
        userId: _filterUserId,
      );
      if (!mounted) return;
      final existingIds = _posts.map((p) => p.id).toSet();
      final uniqueNew =
          nextBatch.where((p) => !existingIds.contains(p.id)).toList();

      setState(() {
        _posts.addAll(uniqueNew);
        _loadedFromServer += nextBatch.length;
        _hasMore = nextBatch.length == ApiConstants.pageSize;
        _isLoadingMore = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoadingMore = false);
      _showMessage(e.toString(), isError: true);
    }
  }

  void _showMessage(String text, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(text),
        backgroundColor: isError ? Theme.of(context).colorScheme.error : null,
      ),
    );
  }

  Future<void> _createPost() async {
    final created = await Navigator.of(context).push<Post>(
      MaterialPageRoute(
        builder: (_) => CreateEditScreen(
          apiService: widget.apiService,
          authors: _authors,
          currentUserId: _currentUserId,
        ),
      ),
    );
    if (created == null || !mounted) return;

    final maxExistingId = _posts.fold<int>(
      ApiConstants.maxServerPostId,
      (maxId, p) => p.id > maxId ? p.id : maxId,
    );
    final nextId = created.id > ApiConstants.maxServerPostId
        ? maxExistingId + 1
        : created.id;
    final createdPost = created.copyWith(id: nextId);

    setState(() {
      if (_filterUserId == null || _filterUserId == createdPost.userId) {
        _posts = [createdPost, ..._posts];
      }
    });
    _showMessage('Пост #${createdPost.id} створено.');
  }

  Future<void> _openPost(Post post) async {
    final result = await Navigator.of(context).push<DetailScreenResult>(
      MaterialPageRoute(
        builder: (_) => DetailScreen(
          initialPost: post,
          apiService: widget.apiService,
          authors: _authors,
          currentUserId: _currentUserId,
        ),
      ),
    );
    if (result == null || !mounted) return;

    if (result.switchedUserId != null) {
      setState(() => _currentUserId = result.switchedUserId!);
    }

    if (result.deleted) {
      setState(() {
        _posts.removeWhere((p) => p.id == post.id);
      });
      _showMessage(
        'Пост #${post.id} та ${result.deletedCommentsCount} коментарів видалено.',
      );
      return;
    }

    if (result.updatedPost != null) {
      final idx = _posts.indexWhere((p) => p.id == result.updatedPost!.id);
      if (idx != -1) {
        setState(() {
          _posts[idx] = result.updatedPost!;
        });
      }
    }
  }

  List<Post> get _visiblePosts {
    final query = _searchController.text.trim().toLowerCase();
    if (query.isEmpty) return _posts;
    return _posts.where((post) {
      final authorName = (_authorNames[post.userId] ?? '').toLowerCase();
      return post.title.toLowerCase().contains(query) ||
          post.body.toLowerCase().contains(query) ||
          authorName.contains(query);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final authorIds = _authors.isNotEmpty
        ? _authors.map((a) => a.id).toList()
        : List<int>.generate(10, (i) => i + 1);

    return Scaffold(
      appBar: AppBar(
        title: const Text(ApiConstants.appTitle),
        actions: [
          PopupMenuButton<int>(
            tooltip: 'Змінити активного автора',
            onSelected: (userId) {
              setState(() => _currentUserId = userId);
              _showMessage('Активний автор: #$userId.');
            },
            itemBuilder: (_) => authorIds
                .map(
                  (id) => PopupMenuItem<int>(
                    value: id,
                    child: Row(
                      children: [
                        Icon(
                          id == _currentUserId
                              ? Icons.radio_button_checked
                              : Icons.radio_button_off,
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _authorNames[id] != null
                                ? '${_authorNames[id]} (#$id)'
                                : 'Автор #$id',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
                .toList(),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              child: Chip(
                avatar: const Icon(Icons.person_outline, size: 18),
                label: Text('Автор #$_currentUserId'),
              ),
            ),
          ),
          IconButton(
            tooltip: 'Оновити стрічку',
            icon: const Icon(Icons.refresh),
            onPressed: _refresh,
          ),
        ],
      ),
      body: FutureBuilder<List<Post>>(
        future: _initialFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting &&
              !_hasLoadedInitial) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError && !_hasLoadedInitial) {
            return AppErrorWidget(
              message: snapshot.error.toString(),
              onRetry: _retryInitial,
            );
          }

          final visible = _visiblePosts;

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
                child: TextField(
                  controller: _searchController,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: 'Пошук постів за заголовком, текстом або автором...',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              _searchController.clear();
                              setState(() {});
                            },
                          )
                        : null,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    isDense: true,
                  ),
                ),
              ),
              SizedBox(
                height: 44,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: [
                    FilterChip(
                      label: const Text('Усі автори'),
                      selected: _filterUserId == null,
                      onSelected: (_) {
                        setState(() => _filterUserId = null);
                        _refresh();
                      },
                    ),
                    const SizedBox(width: 8),
                    for (final id in authorIds) ...[
                      FilterChip(
                        label: Text('Автор #$id'),
                        selected: _filterUserId == id,
                        onSelected: (_) {
                          setState(() => _filterUserId = id);
                          _refresh();
                        },
                      ),
                      const SizedBox(width: 8),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 6),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: _refresh,
                  child: visible.isEmpty
                      ? ListView(
                          children: [
                            SizedBox(
                              height: 360,
                              child: Center(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.article_outlined,
                                      size: 64,
                                      color: colorScheme.outline,
                                    ),
                                    const SizedBox(height: 12),
                                    Text(
                                      'Постів не знайдено',
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        )
                      : ListView.separated(
                          controller: _scrollController,
                          padding: const EdgeInsets.fromLTRB(16, 6, 16, 88),
                          itemCount: visible.length + (_isLoadingMore ? 1 : 0),
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 10),
                          itemBuilder: (context, index) {
                            if (index >= visible.length) {
                              return const Padding(
                                padding: EdgeInsets.symmetric(vertical: 16),
                                child: Center(
                                  child: CircularProgressIndicator(),
                                ),
                              );
                            }

                            final post = visible[index];
                            return ItemCard(
                              post: post,
                              authorName: _authorNames[post.userId],
                              isOwnPost: post.userId == _currentUserId,
                              onTap: () => _openPost(post),
                            );
                          },
                        ),
                ),
              ),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _createPost,
        icon: const Icon(Icons.edit_note),
        label: const Text('Новий пост'),
      ),
    );
  }
}