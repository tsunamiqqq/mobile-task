import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../shared/models/auth_tokens.dart';
import '../../shared/models/file_item.dart';
import '../constants/api_constants.dart';
import '../storage/token_storage.dart';
import 'interceptors/auth_interceptor.dart';
import 'interceptors/cache_interceptor.dart';
import 'interceptors/compression_interceptor.dart';
import 'interceptors/error_interceptor.dart';
import 'interceptors/logging_interceptor.dart';
import 'mock_file_server_adapter.dart';

class FilesListResponse {
  final List<FileItem> files;
  final int usedBytes;
  final int quotaBytes;
  final bool fromCache;

  const FilesListResponse({
    required this.files,
    required this.usedBytes,
    required this.quotaBytes,
    required this.fromCache,
  });
}

class DioClient {
  final Dio dio;
  final Dio refreshDio;
  final TokenStorage tokenStorage;
  final NetworkLogStore logStore;
  final CacheInterceptor cacheInterceptor;
  final MockFileServerAdapter? mockAdapter;

  DioClient._({
    required this.dio,
    required this.refreshDio,
    required this.tokenStorage,
    required this.logStore,
    required this.cacheInterceptor,
    required this.mockAdapter,
  });

  factory DioClient({
    required TokenStorage tokenStorage,
    NetworkLogStore? logStore,
    String baseUrl = ApiConstants.baseUrl,
    bool useMockServer = ApiConstants.useMockServer,
    HttpClientAdapter? customAdapter,
    MockFileServerAdapter? mockAdapter,
    bool enablePrettyLogger = true,
    void Function(AuthTokens tokens)? onTokensRefreshed,
    void Function()? onSessionExpired,
  }) {
    final effectiveLogStore = logStore ?? NetworkLogStore();
    final baseOptions = BaseOptions(
      baseUrl: baseUrl,
      connectTimeout: ApiConstants.connectTimeout,
      receiveTimeout: ApiConstants.receiveTimeout,
      sendTimeout: ApiConstants.sendTimeout,
      validateStatus: (status) => status != null && status < 500,
      headers: const {
        'Accept': 'application/json',
      },
    );

    final dio = Dio(baseOptions);
    final refreshDio = Dio(baseOptions);

    MockFileServerAdapter? activeMockAdapter;
    if (customAdapter != null) {
      dio.httpClientAdapter = customAdapter;
      refreshDio.httpClientAdapter = customAdapter;
      if (customAdapter is MockFileServerAdapter) {
        activeMockAdapter = customAdapter;
      }
    } else if (useMockServer) {
      activeMockAdapter = mockAdapter ?? MockFileServerAdapter();
      dio.httpClientAdapter = activeMockAdapter;
      refreshDio.httpClientAdapter = activeMockAdapter;
    }

    final cacheInterceptor = CacheInterceptor(logStore: effectiveLogStore);

    dio.interceptors.addAll([
      CompressionInterceptor(logStore: effectiveLogStore),
      AuthInterceptor(
        dio: dio,
        refreshDio: refreshDio,
        tokenStorage: tokenStorage,
        logStore: effectiveLogStore,
        onTokensRefreshed: onTokensRefreshed,
        onSessionExpired: onSessionExpired,
      ),
      cacheInterceptor,
      ErrorInterceptor(),
      LoggingInterceptor(logStore: effectiveLogStore),
      if (enablePrettyLogger) LoggingInterceptor.createPrettyLogger(),
    ]);

    return DioClient._(
      dio: dio,
      refreshDio: refreshDio,
      tokenStorage: tokenStorage,
      logStore: effectiveLogStore,
      cacheInterceptor: cacheInterceptor,
      mockAdapter: activeMockAdapter,
    );
  }

  Future<AuthTokens> login({
    required String email,
    required String password,
  }) async {
    final response = await dio.post<Map<String, dynamic>>(
      ApiConstants.loginEndpoint,
      data: {
        'email': email.trim(),
        'password': password,
      },
    );
    final tokens = AuthTokens.fromJson(response.data ?? const {});
    await tokenStorage.saveTokens(tokens);
    cacheInterceptor.invalidate();
    return tokens;
  }

  Future<AuthTokens> register({
    required String name,
    required String email,
    required String password,
  }) async {
    final response = await dio.post<Map<String, dynamic>>(
      ApiConstants.registerEndpoint,
      data: {
        'name': name.trim(),
        'email': email.trim(),
        'password': password,
      },
    );
    final tokens = AuthTokens.fromJson(response.data ?? const {});
    await tokenStorage.saveTokens(tokens);
    cacheInterceptor.invalidate();
    return tokens;
  }

  Future<FilesListResponse> fetchFiles({bool forceRefresh = false}) async {
    final response = await dio.get<Map<String, dynamic>>(
      ApiConstants.filesEndpoint,
      options: Options(extra: {'forceRefresh': forceRefresh}),
    );
    final data = response.data ?? const <String, dynamic>{};
    final rawFiles = (data['files'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(FileItem.fromJson)
        .toList();

    return FilesListResponse(
      files: rawFiles,
      usedBytes: (data['usedBytes'] as num?)?.toInt() ?? 0,
      quotaBytes: (data['quotaBytes'] as num?)?.toInt() ??
          ApiConstants.storageQuotaBytes,
      fromCache: response.extra['fromCache'] == true,
    );
  }

  Stream<List<int>> _chunkedByteStream(Uint8List bytes) async* {
    const chunkSize = ApiConstants.transferChunkBytes;
    var offset = 0;
    while (offset < bytes.length) {
      final end = offset + chunkSize > bytes.length
          ? bytes.length
          : offset + chunkSize;
      yield Uint8List.sublistView(bytes, offset, end);
      offset = end;
    }
  }

  Future<FileItem> uploadFile({
    required String fileName,
    required Uint8List bytes,
    required String mimeType,
    required ProgressCallback onSendProgress,
    required CancelToken cancelToken,
    bool compressImage = true,
    bool simulateError = false,
  }) async {
    final formData = FormData.fromMap({
      'file': MultipartFile.fromStream(
        () => _chunkedByteStream(bytes),
        bytes.length,
        filename: fileName,
      ),
    });

    final response = await dio.post<Map<String, dynamic>>(
      ApiConstants.uploadEndpoint,
      data: formData,
      cancelToken: cancelToken,
      onSendProgress: onSendProgress,
      options: Options(
        headers: {
          'X-File-Name': Uri.encodeComponent(fileName),
          'X-Mime-Type': mimeType,
          if (simulateError) 'X-Simulate-Error': 'true',
        },
        extra: {
          'compressImage': compressImage,
          'mimeType': mimeType,
          'fileName': fileName,
          'originalSizeBytes': bytes.length,
          'rawBytes': bytes,
        },
      ),
    );

    final fileJson =
        (response.data?['file'] as Map<String, dynamic>?) ?? const {};
    return FileItem.fromJson(fileJson).copyWith(bytes: bytes);
  }

  Future<Response<ResponseBody>> downloadFileStream({
    required String fileId,
    required int startByte,
    required CancelToken cancelToken,
  }) {
    return dio.get<ResponseBody>(
      '${ApiConstants.downloadEndpoint}/$fileId',
      cancelToken: cancelToken,
      options: Options(
        responseType: ResponseType.stream,
        headers: {
          if (startByte > 0) 'Range': 'bytes=$startByte-',
        },
      ),
    );
  }

  Future<FileItem> renameFile({
    required String fileId,
    required String newName,
  }) async {
    final response = await dio.patch<Map<String, dynamic>>(
      '${ApiConstants.filesEndpoint}/$fileId',
      data: {'name': newName.trim()},
    );
    final fileJson =
        (response.data?['file'] as Map<String, dynamic>?) ?? const {};
    return FileItem.fromJson(fileJson);
  }

  Future<void> deleteFile(String fileId) async {
    await dio.delete<Map<String, dynamic>>(
      '${ApiConstants.filesEndpoint}/$fileId',
    );
  }

  Future<void> simulateTokenExpiry() async {
    await tokenStorage.markAccessTokenExpired();
    if (mockAdapter != null) {
      mockAdapter!.expireAllAccessTokens();
    } else {
      await dio.post<dynamic>(ApiConstants.expireTokenEndpoint);
    }
    cacheInterceptor.invalidate();
  }

  Uint8List? getPreviewBytes(String fileId) {
    return mockAdapter?.getFileBytes(fileId);
  }

  void clearCache() {
    cacheInterceptor.invalidate();
  }
}