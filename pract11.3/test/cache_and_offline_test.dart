import 'dart:convert';
import 'dart:typed_data';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mini_social_network/core/network/api_endpoints.dart';
import 'package:mini_social_network/core/storage/cache_service.dart';
import 'package:mini_social_network/features/posts/data/posts_repository.dart';

class _FixedResponseAdapter implements HttpClientAdapter {
  final Map<String, dynamic> payload;
  int requestCount = 0;

  _FixedResponseAdapter(this.payload);

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requestCount++;
    return ResponseBody.fromString(
      jsonEncode(payload),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  group('CacheService and offline fallback', () {
    test('detects online/offline connectivity and simulateOffline toggle', () async {
      var results = <ConnectivityResult>[ConnectivityResult.wifi];
      final cacheService = CacheService(
        store: MemoryCacheStore(),
        connectivityChecker: () async => results,
      );

      expect(await cacheService.hasConnection(), isTrue);

      cacheService.setSimulateOffline(true);
      expect(await cacheService.hasConnection(), isFalse);
      expect(cacheService.isOfflineNow, isTrue);

      cacheService.setSimulateOffline(false);
      expect(await cacheService.hasConnection(), isTrue);

      results = [ConnectivityResult.none];
      expect(await cacheService.hasConnection(), isFalse);

      await cacheService.dispose();
    });

    test('PostsRepository caches online feed and serves Hive cache offline', () async {
      final cacheService = CacheService(
        store: MemoryCacheStore(),
        connectivityChecker: () async => [ConnectivityResult.wifi],
      );

      final adapter = _FixedResponseAdapter({
        'posts': [
          {
            'id': 1,
            'title': 'Flutter Clean Architecture',
            'body': 'Testing offline cache fallback with Hive and Dio.',
            'tags': ['flutter', 'hive'],
            'reactions': {'likes': 45, 'dislikes': 1},
            'views': 120,
            'userId': 1,
          },
          {
            'id': 2,
            'title': 'Social Feed Design',
            'body': 'Warm coral palette for modern social apps.',
            'tags': ['design', 'coral'],
            'reactions': {'likes': 88, 'dislikes': 3},
            'views': 260,
            'userId': 2,
          },
        ],
        'total': 2,
      });

      final dio = Dio(BaseOptions(baseUrl: ApiEndpoints.baseUrl));
      dio.httpClientAdapter = adapter;

      final repository = PostsRepository(
        dio: dio,
        cacheService: cacheService,
      );

      final onlineResult = await repository.getPosts(limit: 15, skip: 0);
      expect(onlineResult.fromCache, isFalse);
      expect(onlineResult.posts.length, 2);
      expect(adapter.requestCount, 1);

      cacheService.setSimulateOffline(true);

      final offlineResult = await repository.getPosts(limit: 15, skip: 0);
      expect(offlineResult.fromCache, isTrue);
      expect(offlineResult.posts.length, 2);
      expect(offlineResult.posts.first.title, 'Flutter Clean Architecture');
      expect(adapter.requestCount, 1);

      final offlineSearch = await repository.searchPosts('coral');
      expect(offlineSearch.fromCache, isTrue);
      expect(offlineSearch.posts.length, 1);
      expect(offlineSearch.posts.first.id, 2);

      await cacheService.dispose();
    });
  });
}