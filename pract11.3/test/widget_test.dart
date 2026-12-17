import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mini_social_network/core/network/api_endpoints.dart';
import 'package:mini_social_network/core/storage/cache_service.dart';
import 'package:mini_social_network/core/storage/token_storage.dart';
import 'package:mini_social_network/features/auth/data/auth_repository.dart';
import 'package:mini_social_network/features/auth/domain/auth_provider.dart';
import 'package:mini_social_network/features/posts/data/post_model.dart';
import 'package:mini_social_network/features/posts/data/posts_repository.dart';
import 'package:mini_social_network/features/posts/domain/posts_provider.dart';
import 'package:mini_social_network/main.dart';
import 'package:mini_social_network/shared/widgets/post_card.dart';

class _EmptyTokenStorage implements TokenStorage {
  @override
  Future<void> clearTokens() async {}

  @override
  Future<String?> getAccessToken() async => null;

  @override
  Future<String?> getRefreshToken() async => null;

  @override
  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {}
}

void main() {
  testWidgets('renders LoginScreen with demo credentials when unauthenticated', (
    tester,
  ) async {
    final cacheService = CacheService(
      store: MemoryCacheStore(),
      connectivityChecker: () async => [ConnectivityResult.wifi],
    );
    final dio = Dio(BaseOptions(baseUrl: ApiEndpoints.baseUrl));
    final authRepository = AuthRepository(
      dio: dio,
      tokenStorage: _EmptyTokenStorage(),
      cacheService: cacheService,
    );
    final postsRepository = PostsRepository(
      dio: dio,
      cacheService: cacheService,
    );

    final authProvider = AuthProvider(authRepository: authRepository);
    final postsProvider = PostsProvider(
      repository: postsRepository,
      cacheService: cacheService,
    );
    await authProvider.checkAutoLogin();

    await tester.pumpWidget(
      MiniSocialApp(
        authProvider: authProvider,
        postsProvider: postsProvider,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Соціальна мережа'), findsOneWidget);
    expect(find.text('Увійти'), findsOneWidget);
    final usernameField = tester.widget<TextFormField>(
      find.byType(TextFormField).first,
    );
    expect(usernameField.controller?.text, 'maks');
    final passwordField = tester.widget<TextFormField>(
      find.byType(TextFormField).at(1),
    );
    expect(passwordField.controller?.text, 'maximka123');

    postsProvider.dispose();
    await cacheService.dispose();
  });

  testWidgets('PostCard renders tags and handles interactive like tap', (
    tester,
  ) async {
    int likes = 12;
    int reaction = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) {
              return PostCard(
                post: PostModel(
                  id: 10,
                  title: 'Перший пост у стрічці',
                  body: 'Перевірка відображення картки поста та реакцій.',
                  tags: const ['flutter', 'social'],
                  likes: likes,
                  dislikes: 1,
                  views: 95,
                  userId: 3,
                ),
                reaction: reaction,
                onLike: () {
                  setState(() {
                    if (reaction == 1) {
                      reaction = 0;
                      likes--;
                    } else {
                      reaction = 1;
                      likes++;
                    }
                  });
                },
              );
            },
          ),
        ),
      ),
    );

    expect(find.text('Перший пост у стрічці'), findsOneWidget);
    expect(find.text('#flutter'), findsOneWidget);
    expect(find.text('#social'), findsOneWidget);
    expect(find.text('12'), findsOneWidget);

    await tester.tap(find.text('12'));
    await tester.pump();

    expect(find.text('13'), findsOneWidget);
  });
}