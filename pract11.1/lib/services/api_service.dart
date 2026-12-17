import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../constants/api_constants.dart';
import '../models/author.dart';
import '../models/comment.dart';
import '../models/post.dart';

class ApiException implements Exception {
  final String message;
  final int? statusCode;

  const ApiException(this.message, {this.statusCode});

  @override
  String toString() => message;
}

class PostDetailsBundle {
  final Post post;
  final Author? author;
  final List<Comment> comments;

  const PostDetailsBundle({
    required this.post,
    required this.author,
    required this.comments,
  });
}

class ApiService {
  final http.Client _client;
  final String baseUrl;

  ApiService({
    http.Client? client,
    this.baseUrl = ApiConstants.baseUrl,
  }) : _client = client ?? http.Client();

  Uri _buildUri(String path, [Map<String, String>? queryParameters]) {
    return Uri.parse('$baseUrl$path').replace(
      queryParameters: queryParameters,
    );
  }

  Future<http.Response> _execute(
    Future<http.Response> Function() request,
  ) async {
    try {
      final response = await request().timeout(ApiConstants.requestTimeout);
      _validateStatusCode(response);
      return response;
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw const ApiException(
        'Перевищено час очікування відповіді. Спробуйте ще раз.',
      );
    } on http.ClientException {
      throw const ApiException(
        'Немає підключення до інтернету або сервер недоступний.',
      );
    } catch (e) {
      if (e.runtimeType.toString().contains('SocketException')) {
        throw const ApiException(
          'Немає підключення до інтернету. Перевірте мережу.',
        );
      }
      throw const ApiException('Не вдалося виконати HTTP-запит.');
    }
  }

  void _validateStatusCode(http.Response response) {
    final code = response.statusCode;
    if (code >= 200 && code < 300) return;
    if (code == 404) {
      throw const ApiException('Ресурс не знайдено.', statusCode: 404);
    }
    if (code >= 500) {
      throw ApiException(
        'Помилка сервера ($code). Спробуйте пізніше.',
        statusCode: code,
      );
    }
    throw ApiException(
      'Помилка запиту (HTTP $code).',
      statusCode: code,
    );
  }

  dynamic _decodeJson(String body) {
    try {
      return jsonDecode(body);
    } on FormatException {
      throw const ApiException('Отримано некоректну JSON-відповідь від сервера.');
    }
  }

  Future<List<Post>> getPosts({
    int start = 0,
    int limit = ApiConstants.pageSize,
    int? userId,
  }) async {
    final params = <String, String>{
      '_start': '$start',
      '_limit': '$limit',
      if (userId != null) 'userId': '$userId',
    };

    final response = await _execute(
      () => _client.get(
        _buildUri(ApiConstants.postsEndpoint, params),
        headers: ApiConstants.jsonHeaders,
      ),
    );

    final decoded = _decodeJson(response.body);
    if (decoded is! List) {
      throw const ApiException('Отримано некоректну JSON-відповідь від сервера.');
    }
    return decoded
        .map((item) => Post.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<Post> getPostById(int id) async {
    final response = await _execute(
      () => _client.get(
        _buildUri('${ApiConstants.postsEndpoint}/$id'),
        headers: ApiConstants.jsonHeaders,
      ),
    );

    final decoded = _decodeJson(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw const ApiException('Отримано некоректну JSON-відповідь від сервера.');
    }
    return Post.fromJson(decoded);
  }

  Future<List<Author>> getUsers() async {
    final response = await _execute(
      () => _client.get(
        _buildUri(ApiConstants.usersEndpoint),
        headers: ApiConstants.jsonHeaders,
      ),
    );

    final decoded = _decodeJson(response.body);
    if (decoded is! List) {
      throw const ApiException('Отримано некоректну JSON-відповідь від сервера.');
    }
    return decoded
        .map((item) => Author.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<Author> getAuthorById(int userId) async {
    final response = await _execute(
      () => _client.get(
        _buildUri('${ApiConstants.usersEndpoint}/$userId'),
        headers: ApiConstants.jsonHeaders,
      ),
    );

    final decoded = _decodeJson(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw const ApiException('Отримано некоректну JSON-відповідь від сервера.');
    }
    return Author.fromJson(decoded);
  }

  Future<List<Comment>> getCommentsByPostId(int postId) async {
    final response = await _execute(
      () => _client.get(
        _buildUri(ApiConstants.commentsEndpoint, {'postId': '$postId'}),
        headers: ApiConstants.jsonHeaders,
      ),
    );

    final decoded = _decodeJson(response.body);
    if (decoded is! List) {
      throw const ApiException('Отримано некоректну JSON-відповідь від сервера.');
    }
    return decoded
        .map((item) => Comment.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<PostDetailsBundle> getPostDetails(Post initialPost) async {
    final isLocalOnlyPost = initialPost.id > ApiConstants.maxServerPostId;
    final Post post;
    if (isLocalOnlyPost) {
      post = initialPost;
    } else {
      post = await getPostById(initialPost.id);
    }

    Author? author;
    try {
      author = await getAuthorById(post.userId);
    } catch (_) {
      author = null;
    }

    final comments = isLocalOnlyPost
        ? <Comment>[]
        : await getCommentsByPostId(post.id);

    return PostDetailsBundle(
      post: post,
      author: author,
      comments: comments,
    );
  }

  Future<Post> createPost(Post post) async {
    final response = await _execute(
      () => _client.post(
        _buildUri(ApiConstants.postsEndpoint),
        headers: ApiConstants.jsonHeaders,
        body: jsonEncode(post.toJson()),
      ),
    );

    final decoded = _decodeJson(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw const ApiException('Отримано некоректну JSON-відповідь від сервера.');
    }
    final created = Post.fromJson(decoded);
    return post.copyWith(id: created.id > 0 ? created.id : 101);
  }

  Future<Post> updatePost(Post post) async {
    final targetId = post.id > ApiConstants.maxServerPostId ? 1 : post.id;
    final response = await _execute(
      () => _client.put(
        _buildUri('${ApiConstants.postsEndpoint}/$targetId'),
        headers: ApiConstants.jsonHeaders,
        body: jsonEncode(post.toJson()),
      ),
    );

    final decoded = _decodeJson(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw const ApiException('Отримано некоректну JSON-відповідь від сервера.');
    }
    return post;
  }

  Future<Post> patchPost(Post post, Map<String, dynamic> fields) async {
    final targetId = post.id > ApiConstants.maxServerPostId ? 1 : post.id;
    final response = await _execute(
      () => _client.patch(
        _buildUri('${ApiConstants.postsEndpoint}/$targetId'),
        headers: ApiConstants.jsonHeaders,
        body: jsonEncode(fields),
      ),
    );

    final decoded = _decodeJson(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw const ApiException('Отримано некоректну JSON-відповідь від сервера.');
    }
    return post.copyWith(
      title: (fields['title'] as String?) ?? post.title,
      body: (fields['body'] as String?) ?? post.body,
    );
  }

  Future<Comment> createComment(Comment comment) async {
    final response = await _execute(
      () => _client.post(
        _buildUri(ApiConstants.commentsEndpoint),
        headers: ApiConstants.jsonHeaders,
        body: jsonEncode(comment.toJson()),
      ),
    );

    final decoded = _decodeJson(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw const ApiException('Отримано некоректну JSON-відповідь від сервера.');
    }
    final created = Comment.fromJson(decoded);
    return comment.copyWith(
      id: created.id > 0 ? created.id : DateTime.now().millisecondsSinceEpoch,
    );
  }

  Future<int> deletePostWithComments(
    int postId, {
    List<Comment>? knownComments,
  }) async {
    final commentsToDelete = knownComments ??
        (postId <= ApiConstants.maxServerPostId
            ? await getCommentsByPostId(postId)
            : <Comment>[]);

    for (final comment in commentsToDelete) {
      if (comment.id > 0 && comment.id <= 500) {
        await _execute(
          () => _client.delete(
            _buildUri('${ApiConstants.commentsEndpoint}/${comment.id}'),
            headers: ApiConstants.jsonHeaders,
          ),
        );
      }
    }

    final targetId = postId > ApiConstants.maxServerPostId ? 1 : postId;
    await _execute(
      () => _client.delete(
        _buildUri('${ApiConstants.postsEndpoint}/$targetId'),
        headers: ApiConstants.jsonHeaders,
      ),
    );

    return commentsToDelete.length;
  }

  void dispose() {
    _client.close();
  }
}