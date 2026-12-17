import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:file_transfer_manager/core/constants/api_constants.dart';
import 'package:file_transfer_manager/core/network/dio_client.dart';
import 'package:file_transfer_manager/core/network/interceptors/error_interceptor.dart';
import 'package:file_transfer_manager/core/network/mock_file_server_adapter.dart';
import 'package:file_transfer_manager/core/network/sample_bytes_generator.dart';
import 'package:file_transfer_manager/core/storage/token_storage.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late TokenStorage tokenStorage;
  late MockFileServerAdapter mockAdapter;
  late DioClient client;

  setUp(() {
    tokenStorage = TokenStorage(inMemoryOnly: true);
    mockAdapter = MockFileServerAdapter(
      chunkDelay: Duration.zero,
      requestDelay: Duration.zero,
    );
    client = DioClient(
      tokenStorage: tokenStorage,
      mockAdapter: mockAdapter,
      enablePrettyLogger: false,
    );
  });

  group('Auth & AuthInterceptor', () {
    test('login stores valid JWT tokens and rejects invalid credentials', () async {
      final tokens = await client.login(
        email: ApiConstants.demoEmail,
        password: ApiConstants.demoPassword,
      );

      expect(tokens.accessToken, isNotEmpty);
      expect(tokens.refreshToken, isNotEmpty);
      expect(await tokenStorage.getAccessToken(), equals(tokens.accessToken));

      await expectLater(
        () => client.login(
          email: ApiConstants.demoEmail,
          password: 'wrong_password',
        ),
        throwsA(isA<DioException>()),
      );
    });

    test('AuthInterceptor refreshes expired JWT on 401 and retries request', () async {
      final initialTokens = await client.login(
        email: ApiConstants.demoEmail,
        password: ApiConstants.demoPassword,
      );

      await client.simulateTokenExpiry();

      final filesResponse = await client.fetchFiles(forceRefresh: true);
      final updatedAccessToken = await tokenStorage.getAccessToken();

      expect(filesResponse.files, isNotEmpty);
      expect(updatedAccessToken, isNotNull);
      expect(updatedAccessToken, isNot(equals(initialTokens.accessToken)));
      expect(
        client.logStore.entries.any((e) => e.tag == 'REFRESH'),
        isTrue,
      );
    });
  });

  group('CacheInterceptor', () {
    test('caches GET /files and invalidates cache after delete', () async {
      await client.login(
        email: ApiConstants.demoEmail,
        password: ApiConstants.demoPassword,
      );

      final first = await client.fetchFiles();
      expect(first.fromCache, isFalse);
      expect(mockAdapter.getFilesHitCount, equals(1));

      final second = await client.fetchFiles();
      expect(second.fromCache, isTrue);
      expect(mockAdapter.getFilesHitCount, equals(1));

      await client.deleteFile(first.files.first.id);

      final third = await client.fetchFiles();
      expect(third.fromCache, isFalse);
      expect(mockAdapter.getFilesHitCount, equals(2));
      expect(third.files.length, equals(first.files.length - 1));
    });
  });

  group('Upload, Compression, Cancel & Retry', () {
    test('uploads PNG with CompressionInterceptor savings and progress', () async {
      await client.login(
        email: ApiConstants.demoEmail,
        password: ApiConstants.demoPassword,
      );

      final imageBytes = SampleBytesGenerator.generateTealPng(
        width: 120,
        height: 80,
        targetMinBytes: 64 * 1024,
      );
      var progressCallbacks = 0;

      final uploaded = await client.uploadFile(
        fileName: 'test_photo.png',
        bytes: imageBytes,
        mimeType: 'image/png',
        cancelToken: CancelToken(),
        compressImage: true,
        onSendProgress: (sent, total) {
          progressCallbacks += 1;
        },
      );

      expect(progressCallbacks, greaterThan(0));
      expect(uploaded.isCompressed, isTrue);
      expect(uploaded.originalSizeBytes, equals(imageBytes.length));
      expect(uploaded.sizeBytes, lessThan(imageBytes.length));
    });

    test('fails on simulated 503 error and succeeds on retry', () async {
      await client.login(
        email: ApiConstants.demoEmail,
        password: ApiConstants.demoPassword,
      );

      final pdfBytes = SampleBytesGenerator.generateSamplePdfBytes(
        title: 'Retry test',
        body: 'Body',
        targetBytes: 80 * 1024,
      );

      await expectLater(
        () => client.uploadFile(
          fileName: 'retry_doc.pdf',
          bytes: pdfBytes,
          mimeType: 'application/pdf',
          cancelToken: CancelToken(),
          simulateError: true,
          onSendProgress: (_, _) {},
        ),
        throwsA(
          isA<DioException>().having(
            (e) => e.response?.statusCode,
            'statusCode',
            equals(503),
          ),
        ),
      );

      final retried = await client.uploadFile(
        fileName: 'retry_doc.pdf',
        bytes: pdfBytes,
        mimeType: 'application/pdf',
        cancelToken: CancelToken(),
        simulateError: false,
        onSendProgress: (_, _) {},
      );

      expect(retried.name, equals('retry_doc.pdf'));
    });

    test('cancels in-flight upload via CancelToken', () async {
      final slowAdapter = MockFileServerAdapter(
        chunkDelay: const Duration(milliseconds: 25),
        requestDelay: Duration.zero,
      );
      final slowClient = DioClient(
        tokenStorage: tokenStorage,
        mockAdapter: slowAdapter,
        enablePrettyLogger: false,
      );
      await slowClient.login(
        email: ApiConstants.demoEmail,
        password: ApiConstants.demoPassword,
      );

      final payload = SampleBytesGenerator.generateBinaryArchiveBytes(
        targetBytes: 256 * 1024,
      );
      final cancelToken = CancelToken();

      final uploadFuture = slowClient.uploadFile(
        fileName: 'cancelled.zip',
        bytes: payload,
        mimeType: 'application/zip',
        cancelToken: cancelToken,
        onSendProgress: (sent, total) {
          if (sent > 0 && !cancelToken.isCancelled) {
            cancelToken.cancel('User cancelled');
          }
        },
      );

      await expectLater(
        uploadFuture,
        throwsA(
          isA<DioException>().having(
            (e) => e.type,
            'type',
            equals(DioExceptionType.cancel),
          ),
        ),
      );
    });
  });

  group('Download Range Resume & File Management', () {
    test('downloads partial range and resumes remaining bytes with 206', () async {
      await client.login(
        email: ApiConstants.demoEmail,
        password: ApiConstants.demoPassword,
      );

      final list = await client.fetchFiles();
      final target = list.files.first;
      final expectedBytes = mockAdapter.getFileBytes(target.id)!;
      final splitOffset = expectedBytes.length ~/ 2;

      final resumedResponse = await client.downloadFileStream(
        fileId: target.id,
        startByte: splitOffset,
        cancelToken: CancelToken(),
      );

      expect(resumedResponse.statusCode, equals(206));
      final receivedRest = <int>[];
      await for (final chunk in resumedResponse.data!.stream) {
        receivedRest.addAll(chunk);
      }

      final combined = Uint8List.fromList([
        ...expectedBytes.sublist(0, splitOffset),
        ...receivedRest,
      ]);
      expect(combined.length, equals(expectedBytes.length));
      expect(combined, equals(expectedBytes));
    });

    test('renames a remote file via PATCH', () async {
      await client.login(
        email: ApiConstants.demoEmail,
        password: ApiConstants.demoPassword,
      );

      final list = await client.fetchFiles();
      final target = list.files.first;

      final renamed = await client.renameFile(
        fileId: target.id,
        newName: 'renamed_ocean_file.png',
      );
      expect(renamed.name, equals('renamed_ocean_file.png'));
    });
  });

  group('ErrorInterceptor', () {
    test('maps all DioExceptionType values to readable Ukrainian messages', () {
      final options = RequestOptions(path: '/files');

      final types = <DioExceptionType>[
        DioExceptionType.connectionTimeout,
        DioExceptionType.sendTimeout,
        DioExceptionType.receiveTimeout,
        DioExceptionType.transformTimeout,
        DioExceptionType.cancel,
        DioExceptionType.connectionError,
        DioExceptionType.badCertificate,
        DioExceptionType.unknown,
      ];

      for (final type in types) {
        final message = ErrorInterceptor.mapDioException(
          DioException(requestOptions: options, type: type),
        );
        expect(message, isNotEmpty);
      }

      final badRespMsg = ErrorInterceptor.mapDioException(
        DioException.badResponse(
          statusCode: 503,
          requestOptions: options,
          response: Response<dynamic>(
            requestOptions: options,
            statusCode: 503,
          ),
        ),
      );
      expect(badRespMsg, contains('503'));
    });
  });
}