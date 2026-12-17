abstract final class ApiConstants {
  static const String baseUrl = 'https://jsonplaceholder.typicode.com';
  static const String postsEndpoint = '/posts';
  static const String commentsEndpoint = '/comments';
  static const String usersEndpoint = '/users';

  static const Duration requestTimeout = Duration(seconds: 10);
  static const int pageSize = 15;
  static const int minTitleLength = 10;
  static const int minBodyLength = 50;
  static const int defaultAuthorId = 1;
  static const int maxServerPostId = 100;

  static const String appTitle = 'Блог платформа';

  static const Map<String, String> jsonHeaders = {
    'Content-Type': 'application/json; charset=UTF-8',
    'Accept': 'application/json',
  };
}