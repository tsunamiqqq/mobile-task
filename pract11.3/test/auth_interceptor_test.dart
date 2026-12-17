import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mini_social_network/core/network/api_endpoints.dart';
import 'package:mini_social_network/core/network/interceptors/auth_interceptor.dart';
import 'package:mini_social_network/core/storage/token_storage.dart';

class _InMemoryTokenStorage implements TokenStorage {
  String? _accessToken;
  String? _refreshToken;

  @override
  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    _accessToken = accessToken;
    _refreshToken = refreshToken;
  }

  @override
  Future<String?> getAccessToken() async => _accessToken;

  @override
  Future<String?> getRefreshToken() async => _refreshToken;

  @override
  Future<void> clearTokens() async {
    _accessToken = null;
    _refreshToken = null;
  }
}

typedef _StubResponder = ResponseBody Function(RequestOptions options);

class _StubHttpClientAdapter implements HttpClientAdapter {
  final _StubResponder responder;
  final List<RequestOptions> capturedRequests = [];

  _StubHttpClientAdapter(this.responder);

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    capturedRequests.add(options);
    return responder(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _jsonResponse(Map<String, dynamic> body, int statusCode) {
  return ResponseBody.fromString(
    jsonEncode(body),
    statusCode,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
}

void main() {
  group('AuthInterceptor', () {
    test('attaches Bearer token to protected requests and skips login', () async {
      final tokenStorage = _InMemoryTokenStorage();
      await tokenStorage.saveTokens(
        accessToken: 'initial_access_token',
        refreshToken: 'initial_refresh_token',
      );

      final dio = Dio(BaseOptions(baseUrl: ApiEndpoints.baseUrl));
      final adapter = _StubHttpClientAdapter((options) {
        return _jsonResponse({'ok': true}, 200);
      });
      dio.httpClientAdapter = adapter;
      dio.interceptors.add(
        AuthInterceptor(dio: dio, tokenStorage: tokenStorage),
      );

      await dio.get<Map<String, dynamic>>(ApiEndpoints.me);
      await dio.post<Map<String, dynamic>>(
        ApiEndpoints.login,
        data: {'username': 'maks', 'password': 'maximka123'},
      );

      expect(
        adapter.capturedRequests[0].headers['Authorization'],
        'Bearer initial_access_token',
      );
      expect(
        adapter.capturedRequests[1].headers['Authorization'],
        isNull,
      );
    });

    test('refreshes token on 401 and retries original request', () async {
      final tokenStorage = _InMemoryTokenStorage();
      await tokenStorage.saveTokens(
        accessToken: 'expired_token',
        refreshToken: 'valid_refresh_token',
      );

      final mainDio = Dio(BaseOptions(baseUrl: ApiEndpoints.baseUrl));
      final refreshDio = Dio(BaseOptions(baseUrl: ApiEndpoints.baseUrl));

      int protectedCalls = 0;
      final mainAdapter = _StubHttpClientAdapter((options) {
        protectedCalls++;
        if (options.headers['Authorization'] == 'Bearer expired_token') {
          return _jsonResponse({'message': 'Token expired'}, 401);
        }
        if (options.headers['Authorization'] == 'Bearer fresh_access_token') {
          return _jsonResponse({'id': 1, 'username': 'maks'}, 200);
        }
        return _jsonResponse({'message': 'Unauthorized'}, 401);
      });

      final refreshAdapter = _StubHttpClientAdapter((options) {
        return _jsonResponse({
          'accessToken': 'fresh_access_token',
          'refreshToken': 'fresh_refresh_token',
        }, 200);
      });

      mainDio.httpClientAdapter = mainAdapter;
      refreshDio.httpClientAdapter = refreshAdapter;
      mainDio.interceptors.add(
        AuthInterceptor(
          dio: mainDio,
          refreshDio: refreshDio,
          tokenStorage: tokenStorage,
        ),
      );

      final response = await mainDio.get<Map<String, dynamic>>(ApiEndpoints.me);

      expect(response.statusCode, 200);
      expect(response.data?['username'], 'maks');
      expect(protectedCalls, 2);
      expect(refreshAdapter.capturedRequests.length, 1);
      expect(await tokenStorage.getAccessToken(), 'fresh_access_token');
      expect(await tokenStorage.getRefreshToken(), 'fresh_refresh_token');
    });

    test('clears tokens and triggers onSessionExpired when refresh fails', () async {
      final tokenStorage = _InMemoryTokenStorage();
      await tokenStorage.saveTokens(
        accessToken: 'expired_token',
        refreshToken: 'invalid_refresh_token',
      );

      bool sessionExpiredCalled = false;
      final mainDio = Dio(BaseOptions(baseUrl: ApiEndpoints.baseUrl));
      final refreshDio = Dio(BaseOptions(baseUrl: ApiEndpoints.baseUrl));

      mainDio.httpClientAdapter = _StubHttpClientAdapter((options) {
        return _jsonResponse({'message': 'Token expired'}, 401);
      });
      refreshDio.httpClientAdapter = _StubHttpClientAdapter((options) {
        return _jsonResponse({'message': 'Invalid refresh token'}, 401);
      });

      mainDio.interceptors.add(
        AuthInterceptor(
          dio: mainDio,
          refreshDio: refreshDio,
          tokenStorage: tokenStorage,
          onSessionExpired: () => sessionExpiredCalled = true,
        ),
      );

      await expectLater(
        mainDio.get<Map<String, dynamic>>(ApiEndpoints.me),
        throwsA(isA<DioException>()),
      );

      expect(sessionExpiredCalled, isTrue);
      expect(await tokenStorage.getAccessToken(), isNull);
      expect(await tokenStorage.getRefreshToken(), isNull);
    });
  });
}