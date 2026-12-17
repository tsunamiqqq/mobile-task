class ApiEndpoints {
  ApiEndpoints._();

  static const String baseUrl = 'https://dummyjson.com';

  static const String login = '/auth/login';
  static const String refresh = '/auth/refresh';
  static const String me = '/auth/me';

  static const String posts = '/posts';
  static const String searchPosts = '/posts/search';
  static const String addPost = '/posts/add';
  static const String addComment = '/comments/add';

  static String userPosts(int userId) => '/posts/user/$userId';
  static String postComments(int postId) => '/posts/$postId/comments';
  static String postsByTag(String tag) =>
      '/posts/tag/${Uri.encodeComponent(tag)}';
}