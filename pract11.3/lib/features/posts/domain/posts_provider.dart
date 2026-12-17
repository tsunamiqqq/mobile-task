import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/error/app_exception.dart';
import '../../../core/storage/cache_service.dart';
import '../data/comment_model.dart';
import '../data/post_model.dart';
import '../data/posts_repository.dart';

class PostsProvider extends ChangeNotifier {
  static const int pageSize = 15;

  final PostsRepository _repository;
  final CacheService _cacheService;
  StreamSubscription<bool>? _offlineSubscription;

  List<PostModel> _posts = [];
  final List<PostModel> _localCreatedPosts = [];
  int _totalPosts = 0;
  bool _isLoadingFeed = false;
  bool _isLoadingMore = false;
  String? _feedError;
  bool _isFromCache = false;
  DateTime? _cachedAt;
  bool _isOffline = false;

  String _searchQuery = '';
  String? _selectedTag;
  List<PostModel> _searchResults = [];
  bool _isSearching = false;
  String? _searchError;
  bool _searchFromCache = false;

  List<PostModel> _userPosts = [];
  bool _isLoadingUserPosts = false;
  String? _userPostsError;

  final Map<int, List<CommentModel>> _commentsByPost = {};
  final Set<int> _loadingCommentsFor = {};
  final Map<int, String?> _commentsErrorByPost = {};
  final Set<int> _commentsFromCacheFor = {};
  bool _isSubmittingComment = false;
  bool _isCreatingPost = false;

  final Map<int, int> _userReactions = {};

  PostsProvider({
    required this._repository,
    required this._cacheService,
  }) {
    _isOffline = _cacheService.isOfflineNow;
    _offlineSubscription = _cacheService.onOfflineChanged.listen((offline) {
      if (_isOffline != offline) {
        _isOffline = offline;
        notifyListeners();
      }
    });
  }

  List<PostModel> get posts => List.unmodifiable(_posts);
  int get totalPosts => _totalPosts;
  bool get isLoadingFeed => _isLoadingFeed;
  bool get isLoadingMore => _isLoadingMore;
  String? get feedError => _feedError;
  bool get isFromCache => _isFromCache;
  DateTime? get cachedAt => _cachedAt;
  bool get isOffline => _isOffline;
  bool get simulateOffline => _cacheService.simulateOffline;
  bool get hasMore =>
      !_isFromCache &&
      !_isOffline &&
      _posts.where((p) => !p.isLocal).length < _totalPosts;

  String get searchQuery => _searchQuery;
  String? get selectedTag => _selectedTag;
  List<PostModel> get searchResults => List.unmodifiable(_searchResults);
  bool get isSearching => _isSearching;
  String? get searchError => _searchError;
  bool get searchFromCache => _searchFromCache;

  List<PostModel> get userPosts => List.unmodifiable(_userPosts);
  bool get isLoadingUserPosts => _isLoadingUserPosts;
  String? get userPostsError => _userPostsError;
  bool get isSubmittingComment => _isSubmittingComment;
  bool get isCreatingPost => _isCreatingPost;

  int reactionForPost(int postId) => _userReactions[postId] ?? 0;

  List<CommentModel> commentsForPost(int postId) =>
      List.unmodifiable(_commentsByPost[postId] ?? const []);

  bool isLoadingComments(int postId) => _loadingCommentsFor.contains(postId);

  String? commentsError(int postId) => _commentsErrorByPost[postId];

  bool areCommentsFromCache(int postId) =>
      _commentsFromCacheFor.contains(postId);

  PostModel? findPostById(int postId) {
    for (final post in _posts) {
      if (post.id == postId) {
        return post;
      }
    }
    for (final post in _searchResults) {
      if (post.id == postId) {
        return post;
      }
    }
    for (final post in _userPosts) {
      if (post.id == postId) {
        return post;
      }
    }
    return null;
  }

  Future<void> toggleSimulateOffline(bool enabled) async {
    _cacheService.setSimulateOffline(enabled);
    _isOffline = _cacheService.isOfflineNow;
    notifyListeners();

    if (enabled) {
      await loadFeed(refresh: true);
    } else {
      await loadFeed(refresh: true);
    }
  }

  Future<void> loadFeed({bool refresh = false}) async {
    if (_isLoadingFeed) {
      return;
    }

    if (!refresh || _posts.isEmpty) {
      _isLoadingFeed = true;
    }
    _feedError = null;
    notifyListeners();

    try {
      final online = await _cacheService.hasConnection();
      _isOffline = !online;

      final result = await _repository.getPosts(limit: pageSize, skip: 0);
      final merged = _mergeLocalPosts(result.posts);
      _posts = merged.map(_applySavedReaction).toList();
      _totalPosts = result.total;
      _isFromCache = result.fromCache;
      _cachedAt = result.cachedAt ?? _cacheService.getFeedTimestamp();
      if (!result.fromCache && _localCreatedPosts.isNotEmpty) {
        await _repository.saveFeedCache(_posts);
      }
    } on AppException catch (error) {
      _feedError = error.message;
    } catch (_) {
      _feedError = 'Не вдалося завантажити стрічку постів.';
    } finally {
      _isLoadingFeed = false;
      notifyListeners();
    }
  }

  Future<void> loadMorePosts() async {
    if (_isLoadingMore || _isLoadingFeed || !hasMore) {
      return;
    }

    _isLoadingMore = true;
    notifyListeners();

    try {
      final remoteCount = _posts.where((p) => !p.isLocal).length;
      final result = await _repository.getPosts(
        limit: pageSize,
        skip: remoteCount,
      );

      final existingIds = _posts.map((p) => p.id).toSet();
      final incoming = result.posts
          .where((post) => !existingIds.contains(post.id))
          .map(_applySavedReaction)
          .toList();

      _posts = [..._posts, ...incoming];
      _totalPosts = result.total;
      _isFromCache = result.fromCache;
      if (!result.fromCache) {
        await _repository.saveFeedCache(_posts);
      }
    } on AppException catch (error) {
      _feedError = error.message;
    } catch (_) {
      _feedError = 'Не вдалося довантажити наступну сторінку.';
    } finally {
      _isLoadingMore = false;
      notifyListeners();
    }
  }

  Future<void> searchPosts(String query) async {
    final trimmed = query.trim();
    if (trimmed.startsWith('#') && trimmed.length > 1) {
      await searchByTag(trimmed.substring(1));
      return;
    }

    _selectedTag = null;
    _searchQuery = trimmed;

    if (trimmed.isEmpty) {
      _searchResults = [];
      _searchError = null;
      _searchFromCache = false;
      _isSearching = false;
      notifyListeners();
      return;
    }

    _isSearching = true;
    _searchError = null;
    notifyListeners();

    try {
      final result = await _repository.searchPosts(trimmed);
      final localMatches = _localCreatedPosts.where((post) {
        final lower = trimmed.toLowerCase();
        return post.title.toLowerCase().contains(lower) ||
            post.body.toLowerCase().contains(lower) ||
            post.tags.any((t) => t.toLowerCase().contains(lower));
      });

      final combined = <PostModel>[];
      final seen = <int>{};
      for (final post in [...localMatches, ...result.posts]) {
        if (seen.add(post.id)) {
          combined.add(_applySavedReaction(post));
        }
      }

      _searchResults = combined;
      _searchFromCache = result.fromCache;
    } on AppException catch (error) {
      _searchError = error.message;
    } catch (_) {
      _searchError = 'Помилка під час пошуку постів.';
    } finally {
      _isSearching = false;
      notifyListeners();
    }
  }

  Future<void> searchByTag(String tag) async {
    final cleanTag = tag.trim().replaceFirst(RegExp(r'^#+'), '').toLowerCase();
    if (cleanTag.isEmpty) {
      clearSearch();
      return;
    }

    _selectedTag = cleanTag;
    _searchQuery = '#$cleanTag';
    _isSearching = true;
    _searchError = null;
    notifyListeners();

    try {
      final result = await _repository.searchPostsByTag(cleanTag);
      final localMatches = _localCreatedPosts.where(
        (post) => post.tags.any((t) => t.toLowerCase() == cleanTag),
      );

      final combined = <PostModel>[];
      final seen = <int>{};
      for (final post in [...localMatches, ...result.posts]) {
        if (seen.add(post.id)) {
          combined.add(_applySavedReaction(post));
        }
      }

      _searchResults = combined;
      _searchFromCache = result.fromCache;
    } on AppException catch (error) {
      _searchError = error.message;
    } catch (_) {
      _searchError = 'Помилка під час пошуку постів.';
    } finally {
      _isSearching = false;
      notifyListeners();
    }
  }

  void clearSearch() {
    _searchQuery = '';
    _selectedTag = null;
    _searchResults = [];
    _searchError = null;
    _searchFromCache = false;
    _isSearching = false;
    notifyListeners();
  }

  Future<void> loadUserPosts(int userId) async {
    if (_isLoadingUserPosts) {
      return;
    }

    _isLoadingUserPosts = true;
    _userPostsError = null;
    notifyListeners();

    try {
      final result = await _repository.getUserPosts(userId);
      final localForUser =
          _localCreatedPosts.where((post) => post.userId == userId);

      final combined = <PostModel>[];
      final seen = <int>{};
      for (final post in [...localForUser, ...result.posts]) {
        if (seen.add(post.id)) {
          combined.add(_applySavedReaction(post));
        }
      }

      _userPosts = combined;
    } on AppException catch (error) {
      _userPostsError = error.message;
    } catch (_) {
      _userPostsError = 'Не вдалося завантажити ваші пости.';
    } finally {
      _isLoadingUserPosts = false;
      notifyListeners();
    }
  }

  Future<void> loadComments(PostModel post) async {
    if (_loadingCommentsFor.contains(post.id)) {
      return;
    }

    _loadingCommentsFor.add(post.id);
    _commentsErrorByPost[post.id] = null;
    notifyListeners();

    try {
      final result = await _repository.getPostComments(
        post.id,
        isLocalPost: post.isLocal,
      );
      _commentsByPost[post.id] = result.comments;
      if (result.fromCache) {
        _commentsFromCacheFor.add(post.id);
      } else {
        _commentsFromCacheFor.remove(post.id);
      }
    } on AppException catch (error) {
      _commentsErrorByPost[post.id] = error.message;
    } catch (_) {
      _commentsErrorByPost[post.id] = 'Не вдалося завантажити коментарі.';
    } finally {
      _loadingCommentsFor.remove(post.id);
      notifyListeners();
    }
  }

  Future<String?> addComment({
    required PostModel post,
    required int userId,
    required String body,
    required String username,
    required String fullName,
  }) async {
    _isSubmittingComment = true;
    notifyListeners();

    try {
      final created = await _repository.addComment(
        postId: post.id,
        userId: userId,
        body: body,
        username: username,
        fullName: fullName,
        isLocalPost: post.isLocal,
      );
      final current = _commentsByPost[post.id] ?? const [];
      final updated = [created, ...current];
      _commentsByPost[post.id] = updated;
      await _repository.saveCommentsCache(post.id, updated);
      _isSubmittingComment = false;
      notifyListeners();
      return null;
    } on AppException catch (error) {
      _isSubmittingComment = false;
      notifyListeners();
      return error.message;
    } catch (_) {
      _isSubmittingComment = false;
      notifyListeners();
      return 'Не вдалося додати коментар.';
    }
  }

  Future<PostModel?> createPost({
    required String title,
    required String body,
    required int userId,
    required List<String> tags,
  }) async {
    _isCreatingPost = true;
    notifyListeners();

    try {
      final created = await _repository.createPost(
        title: title,
        body: body,
        userId: userId,
        tags: tags,
      );

      _localCreatedPosts.insert(0, created);
      _posts = [created, ..._posts];
      _userPosts = [created, ..._userPosts];
      await _repository.saveFeedCache(_posts);
      await _repository.saveUserPostsCache(userId, _userPosts);

      _isCreatingPost = false;
      notifyListeners();
      return created;
    } on AppException {
      _isCreatingPost = false;
      notifyListeners();
      rethrow;
    } catch (_) {
      _isCreatingPost = false;
      notifyListeners();
      throw const AppException('Не вдалося опублікувати пост.');
    }
  }

  void toggleLike(int postId) {
    final current = _userReactions[postId] ?? 0;
    final next = current == 1 ? 0 : 1;
    _updateReaction(postId, previous: current, next: next);
  }

  void toggleDislike(int postId) {
    final current = _userReactions[postId] ?? 0;
    final next = current == -1 ? 0 : -1;
    _updateReaction(postId, previous: current, next: next);
  }

  void _updateReaction(
    int postId, {
    required int previous,
    required int next,
  }) {
    _userReactions[postId] = next;

    int likeDelta = 0;
    int dislikeDelta = 0;

    if (previous == 1) {
      likeDelta -= 1;
    } else if (previous == -1) {
      dislikeDelta -= 1;
    }

    if (next == 1) {
      likeDelta += 1;
    } else if (next == -1) {
      dislikeDelta += 1;
    }

    PostModel applyDelta(PostModel post) {
      if (post.id != postId) {
        return post;
      }
      final updatedLikes = (post.likes + likeDelta).clamp(0, 1 << 30);
      final updatedDislikes = (post.dislikes + dislikeDelta).clamp(0, 1 << 30);
      return post.copyWith(
        likes: updatedLikes,
        dislikes: updatedDislikes,
      );
    }

    _posts = _posts.map(applyDelta).toList();
    _searchResults = _searchResults.map(applyDelta).toList();
    _userPosts = _userPosts.map(applyDelta).toList();
    for (int i = 0; i < _localCreatedPosts.length; i++) {
      _localCreatedPosts[i] = applyDelta(_localCreatedPosts[i]);
    }

    notifyListeners();
  }

  List<PostModel> _mergeLocalPosts(List<PostModel> remotePosts) {
    if (_localCreatedPosts.isEmpty) {
      return remotePosts;
    }
    final seen = <int>{};
    final result = <PostModel>[];
    for (final post in [..._localCreatedPosts, ...remotePosts]) {
      if (seen.add(post.id)) {
        result.add(post);
      }
    }
    return result;
  }

  PostModel _applySavedReaction(PostModel post) {
    final reaction = _userReactions[post.id] ?? 0;
    if (reaction == 1 && !post.isLocal) {
      return post.copyWith(likes: post.likes + 1);
    }
    if (reaction == -1 && !post.isLocal) {
      return post.copyWith(dislikes: post.dislikes + 1);
    }
    return post;
  }

  void reset() {
    _posts = [];
    _localCreatedPosts.clear();
    _totalPosts = 0;
    _feedError = null;
    _isFromCache = false;
    _cachedAt = null;
    _searchQuery = '';
    _selectedTag = null;
    _searchResults = [];
    _searchError = null;
    _userPosts = [];
    _userPostsError = null;
    _commentsByPost.clear();
    _loadingCommentsFor.clear();
    _commentsErrorByPost.clear();
    _commentsFromCacheFor.clear();
    _userReactions.clear();
    notifyListeners();
  }

  @override
  void dispose() {
    _offlineSubscription?.cancel();
    super.dispose();
  }
}