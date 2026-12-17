import 'package:dio/dio.dart';

import '../../../core/error/app_exception.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/storage/cache_service.dart';
import 'comment_model.dart';
import 'post_model.dart';

class PostsPageResult {
  final List<PostModel> posts;
  final int total;
  final bool fromCache;
  final DateTime? cachedAt;

  const PostsPageResult({
    required this.posts,
    required this.total,
    this.fromCache = false,
    this.cachedAt,
  });
}

class CommentsResult {
  final List<CommentModel> comments;
  final bool fromCache;

  const CommentsResult({
    required this.comments,
    this.fromCache = false,
  });
}

class PostsRepository {
  final Dio _dio;
  final CacheService _cacheService;
  int _localIdCounter = 1000;

  PostsRepository({
    required this._dio,
    required this._cacheService,
  });

  Future<PostsPageResult> getPosts({
    int limit = 15,
    int skip = 0,
  }) async {
    final online = await _cacheService.hasConnection();
    if (!online) {
      return _readCachedFeedOrThrow(skip: skip);
    }

    try {
      final response = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.posts,
        queryParameters: {
          'limit': limit,
          'skip': skip,
        },
      );

      final data = response.data;
      final rawPosts = (data?['posts'] as List<dynamic>?) ?? const [];
      final posts = rawPosts
          .whereType<Map<String, dynamic>>()
          .map(PostModel.fromJson)
          .toList();
      final total = (data?['total'] as num?)?.toInt() ?? posts.length;

      if (skip == 0) {
        await saveFeedCache(posts);
      }

      return PostsPageResult(
        posts: posts,
        total: total,
        fromCache: false,
      );
    } on DioException catch (error) {
      final appError = AppException.fromDioException(error);
      if (appError.isNetworkError) {
        final cached = _readCachedPosts();
        if (cached != null && cached.isNotEmpty) {
          return PostsPageResult(
            posts: skip == 0 ? cached : const [],
            total: cached.length,
            fromCache: true,
            cachedAt: _cacheService.getFeedTimestamp(),
          );
        }
      }
      throw appError;
    }
  }

  Future<PostsPageResult> searchPosts(
    String query, {
    int limit = 20,
    int skip = 0,
  }) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) {
      return const PostsPageResult(posts: [], total: 0);
    }

    final online = await _cacheService.hasConnection();
    if (!online) {
      final cachedMatches = _searchInCache(trimmed);
      return PostsPageResult(
        posts: cachedMatches,
        total: cachedMatches.length,
        fromCache: true,
        cachedAt: _cacheService.getFeedTimestamp(),
      );
    }

    try {
      final response = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.searchPosts,
        queryParameters: {
          'q': trimmed,
          'limit': limit,
          'skip': skip,
        },
      );

      final data = response.data;
      final rawPosts = (data?['posts'] as List<dynamic>?) ?? const [];
      final posts = rawPosts
          .whereType<Map<String, dynamic>>()
          .map(PostModel.fromJson)
          .toList();
      final total = (data?['total'] as num?)?.toInt() ?? posts.length;

      return PostsPageResult(
        posts: posts,
        total: total,
        fromCache: false,
      );
    } on DioException catch (error) {
      final appError = AppException.fromDioException(error);
      if (appError.isNetworkError) {
        final cachedMatches = _searchInCache(trimmed);
        return PostsPageResult(
          posts: cachedMatches,
          total: cachedMatches.length,
          fromCache: true,
          cachedAt: _cacheService.getFeedTimestamp(),
        );
      }
      throw appError;
    }
  }

  Future<PostsPageResult> searchPostsByTag(
    String tag, {
    int limit = 20,
    int skip = 0,
  }) async {
    final cleanTag = tag.trim().replaceFirst(RegExp(r'^#+'), '').toLowerCase();
    if (cleanTag.isEmpty) {
      return const PostsPageResult(posts: [], total: 0);
    }

    final online = await _cacheService.hasConnection();
    if (!online) {
      final cachedMatches = _searchTagInCache(cleanTag);
      return PostsPageResult(
        posts: cachedMatches,
        total: cachedMatches.length,
        fromCache: true,
        cachedAt: _cacheService.getFeedTimestamp(),
      );
    }

    try {
      final response = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.postsByTag(cleanTag),
        queryParameters: {
          'limit': limit,
          'skip': skip,
        },
      );

      final data = response.data;
      final rawPosts = (data?['posts'] as List<dynamic>?) ?? const [];
      final posts = rawPosts
          .whereType<Map<String, dynamic>>()
          .map(PostModel.fromJson)
          .where(
            (post) => post.tags.any((t) => t.toLowerCase() == cleanTag),
          )
          .toList();
      final total = (data?['total'] as num?)?.toInt() ?? posts.length;

      return PostsPageResult(
        posts: posts,
        total: total,
        fromCache: false,
      );
    } on DioException catch (error) {
      final appError = AppException.fromDioException(error);
      if (appError.isNetworkError) {
        final cachedMatches = _searchTagInCache(cleanTag);
        return PostsPageResult(
          posts: cachedMatches,
          total: cachedMatches.length,
          fromCache: true,
          cachedAt: _cacheService.getFeedTimestamp(),
        );
      }
      throw appError;
    }
  }

  Future<PostsPageResult> getUserPosts(int userId) async {
    final online = await _cacheService.hasConnection();
    if (!online) {
      final cached = _readCachedUserPosts(userId);
      return PostsPageResult(
        posts: cached,
        total: cached.length,
        fromCache: true,
        cachedAt: _cacheService.getFeedTimestamp(),
      );
    }

    try {
      final response = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.userPosts(userId),
      );
      final data = response.data;
      final rawPosts = (data?['posts'] as List<dynamic>?) ?? const [];
      final posts = rawPosts
          .whereType<Map<String, dynamic>>()
          .map(PostModel.fromJson)
          .toList();
      final total = (data?['total'] as num?)?.toInt() ?? posts.length;

      await _cacheService.saveUserPosts(
        userId,
        posts.map((post) => post.toJson()).toList(),
      );

      return PostsPageResult(
        posts: posts,
        total: total,
        fromCache: false,
      );
    } on DioException catch (error) {
      final appError = AppException.fromDioException(error);
      if (appError.isNetworkError) {
        final cached = _readCachedUserPosts(userId);
        if (cached.isNotEmpty) {
          return PostsPageResult(
            posts: cached,
            total: cached.length,
            fromCache: true,
            cachedAt: _cacheService.getFeedTimestamp(),
          );
        }
      }
      throw appError;
    }
  }

  Future<CommentsResult> getPostComments(
    int postId, {
    bool isLocalPost = false,
  }) async {
    if (isLocalPost) {
      final cached = _readCachedComments(postId);
      return CommentsResult(comments: cached ?? const [], fromCache: false);
    }

    final online = await _cacheService.hasConnection();
    if (!online) {
      final cached = _readCachedComments(postId);
      if (cached != null) {
        return CommentsResult(comments: cached, fromCache: true);
      }
      return const CommentsResult(comments: [], fromCache: true);
    }

    try {
      final response = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.postComments(postId),
      );
      final data = response.data;
      final rawComments = (data?['comments'] as List<dynamic>?) ?? const [];
      final comments = rawComments
          .whereType<Map<String, dynamic>>()
          .map(CommentModel.fromJson)
          .toList();

      await _cacheService.savePostComments(
        postId,
        comments.map((comment) => comment.toJson()).toList(),
      );

      return CommentsResult(comments: comments, fromCache: false);
    } on DioException catch (error) {
      final appError = AppException.fromDioException(error);
      if (appError.isNetworkError) {
        final cached = _readCachedComments(postId);
        if (cached != null) {
          return CommentsResult(comments: cached, fromCache: true);
        }
      }
      throw appError;
    }
  }

  Future<CommentModel> addComment({
    required int postId,
    required int userId,
    required String body,
    required String username,
    required String fullName,
    bool isLocalPost = false,
  }) async {
    final trimmed = body.trim();
    if (trimmed.isEmpty) {
      throw const AppException('Текст коментаря не може бути порожнім.');
    }

    final online = await _cacheService.hasConnection();
    if (!online) {
      throw const AppException(
        'В офлайн-режимі неможливо надіслати новий коментар.',
        isNetworkError: true,
      );
    }

    if (isLocalPost) {
      return CommentModel(
        id: ++_localIdCounter,
        body: trimmed,
        postId: postId,
        likes: 0,
        userId: userId,
        username: username,
        fullName: fullName,
      );
    }

    try {
      final response = await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.addComment,
        data: {
          'body': trimmed,
          'postId': postId,
          'userId': userId,
        },
      );
      final data = response.data;
      if (data == null) {
        throw const AppException('Не вдалося створити коментар.');
      }
      final created = CommentModel.fromJson(data);
      return CommentModel(
        id: created.id == 0 ? ++_localIdCounter : created.id,
        body: created.body.isEmpty ? trimmed : created.body,
        postId: postId,
        likes: created.likes,
        userId: userId,
        username: username.isNotEmpty ? username : created.username,
        fullName: fullName.isNotEmpty ? fullName : created.fullName,
      );
    } on DioException catch (error) {
      throw AppException.fromDioException(error);
    }
  }

  Future<PostModel> createPost({
    required String title,
    required String body,
    required int userId,
    required List<String> tags,
  }) async {
    final online = await _cacheService.hasConnection();
    if (!online) {
      throw const AppException(
        'В офлайн-режимі неможливо опублікувати новий пост.',
        isNetworkError: true,
      );
    }

    try {
      final response = await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.addPost,
        data: {
          'title': title.trim(),
          'body': body.trim(),
          'userId': userId,
          'tags': tags,
        },
      );

      final data = response.data;
      final serverId = (data?['id'] as num?)?.toInt();
      final uniqueId = (serverId != null && serverId > 0)
          ? serverId + (_localIdCounter++ - 1000)
          : ++_localIdCounter;

      return PostModel(
        id: uniqueId,
        title: title.trim(),
        body: body.trim(),
        tags: tags,
        likes: 0,
        dislikes: 0,
        views: 1,
        userId: userId,
        isLocal: true,
      );
    } on DioException catch (error) {
      throw AppException.fromDioException(error);
    }
  }

  Future<void> saveFeedCache(List<PostModel> posts) async {
    await _cacheService.saveJson(
      CacheService.feedPostsKey,
      posts.map((post) => post.toJson()).toList(),
    );
    await _cacheService.saveFeedTimestamp(DateTime.now());
  }

  Future<void> saveCommentsCache(int postId, List<CommentModel> comments) async {
    await _cacheService.savePostComments(
      postId,
      comments.map((comment) => comment.toJson()).toList(),
    );
  }

  Future<void> saveUserPostsCache(int userId, List<PostModel> posts) async {
    await _cacheService.saveUserPosts(
      userId,
      posts.map((post) => post.toJson()).toList(),
    );
  }

  PostsPageResult _readCachedFeedOrThrow({required int skip}) {
    final cached = _readCachedPosts();
    if (cached != null && cached.isNotEmpty) {
      return PostsPageResult(
        posts: skip == 0 ? cached : const [],
        total: cached.length,
        fromCache: true,
        cachedAt: _cacheService.getFeedTimestamp(),
      );
    }
    throw const AppException(
      'Немає з\'єднання з інтернетом, а локальний кеш стрічки ще порожній.',
      isNetworkError: true,
    );
  }

  List<PostModel>? _readCachedPosts() {
    final raw = _cacheService.readJson<List<dynamic>>(
      CacheService.feedPostsKey,
    );
    if (raw == null) {
      return null;
    }
    return raw
        .whereType<Map<String, dynamic>>()
        .map(PostModel.fromJson)
        .toList();
  }

  List<PostModel> _searchInCache(String query) {
    final cached = _readCachedPosts() ?? const [];
    final lower = query.toLowerCase();
    return cached.where((post) {
      final matchesTitle = post.title.toLowerCase().contains(lower);
      final matchesBody = post.body.toLowerCase().contains(lower);
      final matchesTag = post.tags.any((t) => t.toLowerCase().contains(lower));
      return matchesTitle || matchesBody || matchesTag;
    }).toList();
  }

  List<PostModel> _searchTagInCache(String tag) {
    final cached = _readCachedPosts() ?? const [];
    final lower = tag.toLowerCase();
    return cached
        .where((post) => post.tags.any((t) => t.toLowerCase() == lower))
        .toList();
  }

  List<PostModel> _readCachedUserPosts(int userId) {
    final cached = _cacheService.getUserPosts(userId);
    if (cached != null) {
      return cached.map(PostModel.fromJson).toList();
    }
    final feed = _readCachedPosts() ?? const [];
    return feed.where((post) => post.userId == userId).toList();
  }

  List<CommentModel>? _readCachedComments(int postId) {
    final cached = _cacheService.getPostComments(postId);
    if (cached == null) {
      return null;
    }
    return cached.map(CommentModel.fromJson).toList();
  }
}