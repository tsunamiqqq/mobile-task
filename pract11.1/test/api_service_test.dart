import 'dart:convert';

import 'package:blog_platform/models/comment.dart';
import 'package:blog_platform/models/post.dart';
import 'package:blog_platform/services/api_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test('GET /posts парсить список постів із параметрами пагінації', () async {
    Uri? requestedUri;
    final mockClient = MockClient((request) async {
      requestedUri = request.url;
      return http.Response(
        jsonEncode([
          {
            'id': 1,
            'userId': 1,
            'title': 'Перший тестовий пост у блозі',
            'body': 'Текст першого поста для перевірки GET запиту та парсингу JSON.',
          },
        ]),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    });

    final service = ApiService(client: mockClient);
    final posts = await service.getPosts(start: 15, limit: 15);

    expect(requestedUri?.queryParameters['_start'], '15');
    expect(requestedUri?.queryParameters['_limit'], '15');
    expect(posts.length, 1);
    expect(posts.first.title, 'Перший тестовий пост у блозі');
  });

  test('POST /posts, PUT /posts/{id}, POST /comments працюють коректно', () async {
    final methods = <String>[];
    final mockClient = MockClient((request) async {
      methods.add('${request.method} ${request.url.path}');
      if (request.method == 'POST' && request.url.path == '/posts') {
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        return http.Response(
          jsonEncode({...body, 'id': 101}),
          201,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }
      if (request.method == 'PUT' && request.url.path == '/posts/1') {
        return http.Response(
          request.body,
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }
      if (request.method == 'POST' && request.url.path == '/comments') {
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        return http.Response(
          jsonEncode({...body, 'id': 501}),
          201,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }
      return http.Response('{}', 404);
    });

    final service = ApiService(client: mockClient);

    final created = await service.createPost(
      const Post(
        id: 0,
        userId: 1,
        title: 'Новий пост через POST',
        body: 'Довгий зміст нового поста, який містить більше ніж 50 символів для валідації.',
      ),
    );
    expect(created.id, 101);

    final updated = await service.updatePost(
      const Post(
        id: 1,
        userId: 1,
        title: 'Оновлений заголовок поста',
        body: 'Оновлений текст поста, що також містить достатню кількість символів.',
      ),
    );
    expect(updated.title, 'Оновлений заголовок поста');

    final comment = await service.createComment(
      const Comment(
        id: 0,
        postId: 1,
        name: 'Коментар',
        email: 'user@gmail.com',
        body: 'Чудовий пост!',
      ),
    );
    expect(comment.id, 501);
    expect(methods, ['POST /posts', 'PUT /posts/1', 'POST /comments']);
  });

  test('Каскадне видалення видаляє коментарі та сам пост', () async {
    final deletedPaths = <String>[];
    final mockClient = MockClient((request) async {
      if (request.method == 'GET' && request.url.path == '/comments') {
        return http.Response(
          jsonEncode([
            {
              'id': 11,
              'postId': 5,
              'name': 'C1',
              'email': 'a@b.com',
              'body': 'Text 1',
            },
            {
              'id': 12,
              'postId': 5,
              'name': 'C2',
              'email': 'c@d.com',
              'body': 'Text 2',
            },
          ]),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }
      if (request.method == 'DELETE') {
        deletedPaths.add(request.url.path);
        return http.Response('{}', 200);
      }
      return http.Response('{}', 404);
    });

    final service = ApiService(client: mockClient);
    final deletedCommentsCount = await service.deletePostWithComments(5);

    expect(deletedCommentsCount, 2);
    expect(deletedPaths, ['/comments/11', '/comments/12', '/posts/5']);
  });

  test('Обробка помилок 404, 500, некоректного JSON та відсутності мережі', () async {
    final service404 = ApiService(
      client: MockClient((_) async => http.Response('Not Found', 404)),
    );
    await expectLater(
      service404.getPostById(9999),
      throwsA(isA<ApiException>().having((e) => e.statusCode, 'statusCode', 404)),
    );

    final service500 = ApiService(
      client: MockClient((_) async => http.Response('Server Error', 500)),
    );
    await expectLater(
      service500.getPosts(),
      throwsA(isA<ApiException>().having((e) => e.statusCode, 'statusCode', 500)),
    );

    final serviceInvalidJson = ApiService(
      client: MockClient((_) async => http.Response('{not-valid-json', 200)),
    );
    await expectLater(
      serviceInvalidJson.getPosts(),
      throwsA(isA<ApiException>()),
    );

    final serviceOffline = ApiService(
      client: MockClient((_) async => throw http.ClientException('No internet')),
    );
    await expectLater(
      serviceOffline.getPosts(),
      throwsA(isA<ApiException>()),
    );
  });
}