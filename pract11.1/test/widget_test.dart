import 'dart:convert';

import 'package:blog_platform/main.dart';
import 'package:blog_platform/services/api_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  testWidgets('Відображення стрічки постів, деталей та стану помилки з Retry', (
    tester,
  ) async {
    var shouldFail = true;

    final mockClient = MockClient((request) async {
      if (shouldFail) {
        return http.Response('Server Error', 500);
      }
      if (request.url.path == '/posts') {
        return http.Response(
          jsonEncode([
            {
              'id': 1,
              'userId': 1,
              'title': 'Тестовий пост у стрічці блогу',
              'body':
                  'Це **жирний** текст поста, що містить достатньо символів для перегляду деталей.',
            },
          ]),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }
      if (request.url.path == '/posts/1') {
        return http.Response(
          jsonEncode({
            'id': 1,
            'userId': 1,
            'title': 'Тестовий пост у стрічці блогу',
            'body':
                'Це **жирний** текст поста, що містить достатньо символів для перегляду деталей.',
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }
      if (request.url.path == '/users' || request.url.path == '/users/1') {
        final user = {
          'id': 1,
          'name': 'Олена Коваленко',
          'username': 'olena',
          'email': 'olena@gmail.com',
          'phone': '+380501112233',
          'website': 'gmail.com',
          'address': {'city': 'Київ'},
          'company': {'name': 'Tech UA'},
        };
        return http.Response(
          jsonEncode(request.url.path == '/users' ? [user] : user),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }
      if (request.url.path == '/comments') {
        return http.Response(
          jsonEncode([
            {
              'id': 1,
              'postId': 1,
              'name': 'Перший коментар',
              'email': 'reader@gmail.com',
              'body': 'Дякую за статтю!',
            },
          ]),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }
      return http.Response('{}', 404);
    });

    final apiService = ApiService(client: mockClient);

    await tester.pumpWidget(BlogPlatformApp(apiService: apiService));
    await tester.pumpAndSettle();

    expect(find.text('Помилка завантаження'), findsOneWidget);
    expect(find.text('Повторити'), findsOneWidget);

    shouldFail = false;
    await tester.tap(find.text('Повторити'));
    await tester.pumpAndSettle();

    expect(find.text('Тестовий пост у стрічці блогу'), findsOneWidget);

    await tester.tap(find.text('Тестовий пост у стрічці блогу'));
    await tester.pumpAndSettle();

    expect(find.text('Коментарі'), findsOneWidget);
    expect(find.text('Перший коментар'), findsOneWidget);
  });
}