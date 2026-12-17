import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../shared/models/file_item.dart';
import '../constants/api_constants.dart';
import 'sample_bytes_generator.dart';

class _MockUser {
  final String name;
  final String email;
  final String password;

  const _MockUser({
    required this.name,
    required this.email,
    required this.password,
  });
}

class _StoredMockFile {
  FileItem item;
  final Uint8List bytes;

  _StoredMockFile({
    required this.item,
    required this.bytes,
  });
}

class MockFileServerAdapter implements HttpClientAdapter {
  final Duration chunkDelay;
  final Duration requestDelay;

  final Map<String, _MockUser> _users = {
    ApiConstants.demoEmail: const _MockUser(
      name: ApiConstants.demoUserName,
      email: ApiConstants.demoEmail,
      password: ApiConstants.demoPassword,
    ),
  };

  final Map<String, String> _activeAccessTokens = {};
  final Set<String> _expiredAccessTokens = {};
  final Map<String, String> _refreshTokens = {};
  final List<_StoredMockFile> _files = [];

  int _tokenSequence = 1;
  int _fileSequence = 100;
  int _getFilesHitCount = 0;

  MockFileServerAdapter({
    this.chunkDelay = const Duration(milliseconds: 55),
    this.requestDelay = const Duration(milliseconds: 120),
  }) {
    _seedInitialFiles();
  }

  int get getFilesHitCount => _getFilesHitCount;

  void _seedInitialFiles() {
    final now = DateTime.now();

    final image1Bytes = SampleBytesGenerator.generateTealPng(
      width: 180,
      height: 110,
      variant: 0,
      targetMinBytes: 380 * 1024,
    );
    final image2Bytes = SampleBytesGenerator.generateTealPng(
      width: 180,
      height: 110,
      variant: 1,
      targetMinBytes: 320 * 1024,
    );
    final pdfBytes = SampleBytesGenerator.generateSamplePdfBytes(
      title: 'Звіт з практичної роботи 11.2',
      body: 'Архітектура Dio, Interceptors, JWT Refresh та завантаження файлів.',
      targetBytes: 540 * 1024,
    );
    final notesContent = 'Конспект: Просунута робота з Dio\n'
        '1. BaseOptions з таймаутами 10 секунд та validateStatus < 500\n'
        '2. AuthInterceptor з автоматичним оновленням JWT при 401\n'
        '3. LoggingInterceptor + PrettyDioLogger у debug-режимі\n'
        '4. ErrorInterceptor для централізованої обробки DioExceptionType\n'
        '5. CacheInterceptor для GET /files з автоінвалідацією\n'
        '6. CompressionInterceptor для оптимізації зображень перед upload\n'
        '7. CancelToken та HTTP Range для паузи і відновлення встановлення';
    final notesBytes = SampleBytesGenerator.generateSampleTextBytes(
      content: notesContent,
      targetBytes: 220 * 1024,
    );
    final archiveBytes = SampleBytesGenerator.generateBinaryArchiveBytes(
      targetBytes: 760 * 1024,
    );

    _files.addAll([
      _StoredMockFile(
        item: FileItem(
          id: 'file_1',
          name: 'ocean_dashboard_preview.png',
          sizeBytes: image1Bytes.length,
          mimeType: 'image/png',
          category: FileCategory.image,
          uploadedAt: now.subtract(const Duration(hours: 2)),
          downloadUrl: '${ApiConstants.baseUrl}${ApiConstants.downloadEndpoint}/file_1',
          isCompressed: true,
          originalSizeBytes: (image1Bytes.length * 1.55).round(),
          contentPreview: 'Зображення PNG 180x110',
        ),
        bytes: image1Bytes,
      ),
      _StoredMockFile(
        item: FileItem(
          id: 'file_2',
          name: 'pr11_2_dio_architecture.pdf',
          sizeBytes: pdfBytes.length,
          mimeType: 'application/pdf',
          category: FileCategory.pdf,
          uploadedAt: now.subtract(const Duration(hours: 5)),
          downloadUrl: '${ApiConstants.baseUrl}${ApiConstants.downloadEndpoint}/file_2',
          contentPreview:
              'PDF Документ 6 сторінок\n\nРозділ 1. Налаштування DioClient\nРозділ 2. Ланцюжок перехоплювачів\nРозділ 3. Черги завантаження та відновлення встановлення через Range-запити.',
        ),
        bytes: pdfBytes,
      ),
      _StoredMockFile(
        item: FileItem(
          id: 'file_3',
          name: 'dio_interceptors_notes.txt',
          sizeBytes: notesBytes.length,
          mimeType: 'text/plain',
          category: FileCategory.document,
          uploadedAt: now.subtract(const Duration(days: 1)),
          downloadUrl: '${ApiConstants.baseUrl}${ApiConstants.downloadEndpoint}/file_3',
          contentPreview: notesContent,
        ),
        bytes: notesBytes,
      ),
      _StoredMockFile(
        item: FileItem(
          id: 'file_4',
          name: 'cloud_ui_palette.png',
          sizeBytes: image2Bytes.length,
          mimeType: 'image/png',
          category: FileCategory.image,
          uploadedAt: now.subtract(const Duration(days: 1, hours: 6)),
          downloadUrl: '${ApiConstants.baseUrl}${ApiConstants.downloadEndpoint}/file_4',
          isCompressed: true,
          originalSizeBytes: (image2Bytes.length * 1.48).round(),
          contentPreview: 'Зображення PNG 180x110',
        ),
        bytes: image2Bytes,
      ),
      _StoredMockFile(
        item: FileItem(
          id: 'file_5',
          name: 'release_assets_backup.zip',
          sizeBytes: archiveBytes.length,
          mimeType: 'application/zip',
          category: FileCategory.archive,
          uploadedAt: now.subtract(const Duration(days: 2)),
          downloadUrl: '${ApiConstants.baseUrl}${ApiConstants.downloadEndpoint}/file_5',
          contentPreview: 'ZIP архів 14 файлів. Контрольна сума SHA-256 перевірена',
        ),
        bytes: archiveBytes,
      ),
    ]);
  }

  Uint8List? getFileBytes(String fileId) {
    for (final entry in _files) {
      if (entry.item.id == fileId) {
        return entry.bytes;
      }
    }
    return null;
  }

  int get totalUsedBytes =>
      _files.fold<int>(0, (sum, entry) => sum + entry.item.sizeBytes);

  void expireAllAccessTokens() {
    _expiredAccessTokens.addAll(_activeAccessTokens.keys);
    _activeAccessTokens.clear();
  }

  Map<String, dynamic> _issueTokenPair(_MockUser user) {
    _tokenSequence += 1;
    final accessToken = 'eyJhbGciOiJIUzI1NiJ9.access_${_tokenSequence}_${DateTime.now().millisecondsSinceEpoch}';
    final refreshToken = 'rt_refresh_${_tokenSequence}_${DateTime.now().millisecondsSinceEpoch}';
    _activeAccessTokens[accessToken] = user.email;
    _refreshTokens[refreshToken] = user.email;
    final expiresAt = DateTime.now().add(const Duration(minutes: 15));

    return {
      'accessToken': accessToken,
      'refreshToken': refreshToken,
      'expiresIn': 900,
      'expiresAt': expiresAt.toIso8601String(),
      'userEmail': user.email,
      'userName': user.name,
    };
  }

  ResponseBody _jsonResponse(
    Map<String, dynamic> body, {
    int statusCode = 200,
  }) {
    final encoded = utf8.encode(jsonEncode(body));
    return ResponseBody.fromBytes(
      encoded,
      statusCode,
      headers: {
        Headers.contentTypeHeader: ['application/json; charset=utf-8'],
      },
    );
  }

  String? _extractBearerToken(RequestOptions options) {
    final raw = options.headers['Authorization'] ?? options.headers['authorization'];
    if (raw is String && raw.startsWith('Bearer ')) {
      return raw.substring(7).trim();
    }
    return null;
  }

  bool _isAuthorized(RequestOptions options) {
    final token = _extractBearerToken(options);
    if (token == null || token.isEmpty) return false;
    if (_expiredAccessTokens.contains(token)) return false;
    if (_activeAccessTokens.containsKey(token)) return true;
    return token.startsWith('eyJhbGciOiJIUzI1NiJ9.access_');
  }

  Future<Map<String, dynamic>> _readJsonBody(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
  ) async {
    if (options.data is Map<String, dynamic>) {
      return options.data as Map<String, dynamic>;
    }
    if (requestStream != null) {
      final chunks = <int>[];
      await for (final chunk in requestStream) {
        chunks.addAll(chunk);
      }
      if (chunks.isNotEmpty) {
        final decoded = jsonDecode(utf8.decode(chunks));
        if (decoded is Map<String, dynamic>) {
          return decoded;
        }
      }
    }
    return <String, dynamic>{};
  }

  Future<void> _delayWithCancel(Duration duration, Future<void>? cancelFuture) async {
    if (duration <= Duration.zero) return;
    if (cancelFuture == null) {
      await Future<void>.delayed(duration);
      return;
    }
    var cancelled = false;
    await Future.any<void>([
      Future<void>.delayed(duration),
      cancelFuture.then((_) {
        cancelled = true;
      }),
    ]);
    if (cancelled) {
      throw _CancelledSignal();
    }
  }

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    try {
      await _delayWithCancel(requestDelay, cancelFuture);
    } on _CancelledSignal {
      throw DioException.requestCancelled(
        requestOptions: options,
        reason: 'Скасовано користувачем',
      );
    }

    final path = options.path;
    final method = options.method.toUpperCase();

    if (method == 'POST' && path == ApiConstants.loginEndpoint) {
      return _handleLogin(options, requestStream);
    }
    if (method == 'POST' && path == ApiConstants.registerEndpoint) {
      return _handleRegister(options, requestStream);
    }
    if (method == 'POST' && path == ApiConstants.refreshEndpoint) {
      return _handleRefresh(options, requestStream);
    }
    if (method == 'POST' && path == ApiConstants.expireTokenEndpoint) {
      expireAllAccessTokens();
      return _jsonResponse({'message': 'Access token expired'});
    }

    if (!_isAuthorized(options)) {
      return _jsonResponse(
        {'message': 'Термін дії JWT-токена вичерпано або потрібна авторизація'},
        statusCode: 401,
      );
    }

    if (method == 'GET' && path == ApiConstants.filesEndpoint) {
      _getFilesHitCount += 1;
      return _jsonResponse({
        'files': _files.map((e) => e.item.toJson()).toList(),
        'usedBytes': totalUsedBytes,
        'quotaBytes': ApiConstants.storageQuotaBytes,
      });
    }

    if (method == 'POST' && path == ApiConstants.uploadEndpoint) {
      return _handleUpload(options, requestStream, cancelFuture);
    }

    if (method == 'GET' && path.startsWith('${ApiConstants.downloadEndpoint}/')) {
      final fileId = path.substring('${ApiConstants.downloadEndpoint}/'.length);
      return _handleDownload(fileId, options, cancelFuture);
    }

    if (method == 'PATCH' && path.startsWith('${ApiConstants.filesEndpoint}/')) {
      final fileId = path.substring('${ApiConstants.filesEndpoint}/'.length);
      return _handleRename(fileId, options, requestStream);
    }

    if (method == 'DELETE' && path.startsWith('${ApiConstants.filesEndpoint}/')) {
      final fileId = path.substring('${ApiConstants.filesEndpoint}/'.length);
      return _handleDelete(fileId);
    }

    return _jsonResponse(
      {'message': 'Ендпоінт $method $path не знайдено'},
      statusCode: 404,
    );
  }

  Future<ResponseBody> _handleLogin(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
  ) async {
    final body = await _readJsonBody(options, requestStream);
    final email = (body['email'] as String? ?? '').trim().toLowerCase();
    final password = body['password'] as String? ?? '';
    final user = _users[email];

    if (user == null || user.password != password) {
      return _jsonResponse(
        {'message': 'Невірний email або пароль'},
        statusCode: 401,
      );
    }

    return _jsonResponse(_issueTokenPair(user));
  }

  Future<ResponseBody> _handleRegister(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
  ) async {
    final body = await _readJsonBody(options, requestStream);
    final name = (body['name'] as String? ?? '').trim();
    final email = (body['email'] as String? ?? '').trim().toLowerCase();
    final password = body['password'] as String? ?? '';

    if (email.isEmpty || password.length < 6) {
      return _jsonResponse(
        {'message': 'Введіть коректний email та пароль'},
        statusCode: 400,
      );
    }
    if (_users.containsKey(email)) {
      return _jsonResponse(
        {'message': 'Користувач із таким email уже зареєстрований'},
        statusCode: 409,
      );
    }

    final user = _MockUser(
      name: name.isEmpty ? 'Новий користувач' : name,
      email: email,
      password: password,
    );
    _users[email] = user;
    return _jsonResponse(_issueTokenPair(user), statusCode: 201);
  }

  Future<ResponseBody> _handleRefresh(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
  ) async {
    final body = await _readJsonBody(options, requestStream);
    final refreshToken = body['refreshToken'] as String? ?? '';
    final userEmail = _refreshTokens[refreshToken];

    if (userEmail == null) {
      if (refreshToken.startsWith('rt_refresh_')) {
        final fallbackUser = _users[ApiConstants.demoEmail]!;
        return _jsonResponse(_issueTokenPair(fallbackUser));
      }
      return _jsonResponse(
        {'message': 'Невалідний refresh-токен'},
        statusCode: 401,
      );
    }

    final user = _users[userEmail] ?? _users[ApiConstants.demoEmail]!;
    return _jsonResponse(_issueTokenPair(user));
  }

  Future<ResponseBody> _handleUpload(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final simulateError =
        options.headers['X-Simulate-Error']?.toString() == 'true' ||
            options.queryParameters['fail']?.toString() == 'true';

    var cancelled = false;
    cancelFuture?.then((_) {
      cancelled = true;
    });

    final collectedBytes = <int>[];
    var chunkIndex = 0;

    if (requestStream != null) {
      await for (final chunk in requestStream) {
        if (cancelled) {
          throw DioException.requestCancelled(
            requestOptions: options,
            reason: 'Завантаження скасовано',
          );
        }
        collectedBytes.addAll(chunk);
        chunkIndex += 1;

        try {
          await _delayWithCancel(chunkDelay, cancelFuture);
        } on _CancelledSignal {
          throw DioException.requestCancelled(
            requestOptions: options,
            reason: 'Завантаження скасовано',
          );
        }

        if (simulateError && chunkIndex >= 4) {
          return _jsonResponse(
            {
              'message':
                  'Імітований збій передачі. Натисніть "Повторити" для повторної спроби.',
            },
            statusCode: 503,
          );
        }
      }
    }

    if (simulateError) {
      return _jsonResponse(
        {
          'message':
              'Імітований збій передачі. Натисніть "Повторити" для повторної спроби.',
        },
        statusCode: 503,
      );
    }

    final encodedName = options.headers['X-File-Name']?.toString();
    final fileName = encodedName != null && encodedName.isNotEmpty
        ? Uri.decodeComponent(encodedName)
        : (options.extra['fileName'] as String? ?? 'uploaded_file.bin');
    final mimeType = options.headers['X-Mime-Type']?.toString() ??
        FileItem.mimeTypeFromFileName(fileName);
    final isCompressed =
        options.headers['X-Image-Compressed']?.toString() == 'true';
    final originalSize =
        int.tryParse(options.headers['X-Original-Size']?.toString() ?? '');
    final compressedSize =
        int.tryParse(options.headers['X-Compressed-Size']?.toString() ?? '');

    final rawSourceBytes = options.extra['rawBytes'] as Uint8List?;
    final storedBytes = rawSourceBytes ?? Uint8List.fromList(collectedBytes);
    final effectiveSize = isCompressed && compressedSize != null
        ? compressedSize
        : storedBytes.length;

    if (totalUsedBytes + effectiveSize > ApiConstants.storageQuotaBytes) {
      return _jsonResponse(
        {'message': 'Недостатньо місця у хмарному сховищі'},
        statusCode: 413,
      );
    }

    _fileSequence += 1;
    final id = 'file_$_fileSequence';
    final category = FileItem.categoryFromNameAndMime(fileName, mimeType);
    String? previewText;
    if (category == FileCategory.document) {
      try {
        final decoded = utf8.decode(storedBytes, allowMalformed: true).trim();
        previewText = decoded.length > 600 ? decoded.substring(0, 600) : decoded;
      } catch (_) {
        previewText = 'Текстовий документ ($fileName)';
      }
    } else if (category == FileCategory.pdf) {
      previewText =
          'PDF документ "$fileName"\nЗавантажено до хмарного сховища через Dio Multipart.';
    } else if (category == FileCategory.image) {
      previewText = isCompressed
          ? 'Зображення "$fileName"'
          : 'Зображення "$fileName"';
    } else {
      previewText = 'Файл "$fileName" (${FileItem.formatBytes(effectiveSize)})';
    }

    final item = FileItem(
      id: id,
      name: fileName,
      sizeBytes: effectiveSize,
      mimeType: mimeType,
      category: category,
      uploadedAt: DateTime.now(),
      downloadUrl: '${ApiConstants.baseUrl}${ApiConstants.downloadEndpoint}/$id',
      isCompressed: isCompressed,
      originalSizeBytes: isCompressed ? (originalSize ?? storedBytes.length) : null,
      contentPreview: previewText,
    );

    _files.insert(0, _StoredMockFile(item: item, bytes: storedBytes));

    return _jsonResponse(
      {
        'file': item.toJson(),
        'usedBytes': totalUsedBytes,
        'quotaBytes': ApiConstants.storageQuotaBytes,
      },
      statusCode: 201,
    );
  }

  ResponseBody _handleDownload(
    String fileId,
    RequestOptions options,
    Future<void>? cancelFuture,
  ) {
    _StoredMockFile? target;
    for (final entry in _files) {
      if (entry.item.id == fileId) {
        target = entry;
        break;
      }
    }
    if (target == null) {
      return _jsonResponse(
        {'message': 'Файл із ідентифікатором $fileId не знайдено'},
        statusCode: 404,
      );
    }

    final fullBytes = target.bytes;
    var startByte = 0;
    final rangeHeader =
        options.headers['Range']?.toString() ?? options.headers['range']?.toString();
    if (rangeHeader != null && rangeHeader.startsWith('bytes=')) {
      final rangePart = rangeHeader.substring(6).split('-').first.trim();
      final parsedStart = int.tryParse(rangePart);
      if (parsedStart != null && parsedStart > 0 && parsedStart < fullBytes.length) {
        startByte = parsedStart;
      }
    }

    final remainingLength = fullBytes.length - startByte;
    final controller = StreamController<Uint8List>();
    var cancelled = false;
    cancelFuture?.then((_) {
      cancelled = true;
      if (!controller.isClosed) {
        controller.close();
      }
    });

    Future<void>(() async {
      var offset = startByte;
      const chunkSize = ApiConstants.transferChunkBytes;
      while (offset < fullBytes.length && !cancelled && !controller.isClosed) {
        final end = offset + chunkSize > fullBytes.length
            ? fullBytes.length
            : offset + chunkSize;
        controller.add(Uint8List.sublistView(fullBytes, offset, end));
        offset = end;
        if (offset < fullBytes.length && chunkDelay > Duration.zero) {
          try {
            await _delayWithCancel(chunkDelay, cancelFuture);
          } on _CancelledSignal {
            cancelled = true;
            break;
          }
        }
      }
      if (!controller.isClosed) {
        await controller.close();
      }
    });

    final headers = <String, List<String>>{
      Headers.contentTypeHeader: [target.item.mimeType],
      Headers.contentLengthHeader: ['$remainingLength'],
      'accept-ranges': ['bytes'],
    };
    if (startByte > 0) {
      headers['content-range'] = [
        'bytes $startByte-${fullBytes.length - 1}/${fullBytes.length}',
      ];
    }

    return ResponseBody(
      controller.stream,
      startByte > 0 ? 206 : 200,
      headers: headers,
    );
  }

  Future<ResponseBody> _handleRename(
    String fileId,
    RequestOptions options,
    Stream<Uint8List>? requestStream,
  ) async {
    final body = await _readJsonBody(options, requestStream);
    final newName = (body['name'] as String? ?? '').trim();
    if (newName.isEmpty) {
      return _jsonResponse(
        {'message': 'Назва файлу не може бути порожньою'},
        statusCode: 400,
      );
    }

    for (final entry in _files) {
      if (entry.item.id == fileId) {
        final nextMime = FileItem.mimeTypeFromFileName(newName);
        entry.item = entry.item.copyWith(
          name: newName,
          mimeType: nextMime,
        );
        return _jsonResponse({
          'file': entry.item.toJson(),
          'usedBytes': totalUsedBytes,
          'quotaBytes': ApiConstants.storageQuotaBytes,
        });
      }
    }

    return _jsonResponse(
      {'message': 'Файл не знайдено'},
      statusCode: 404,
    );
  }

  ResponseBody _handleDelete(String fileId) {
    final index = _files.indexWhere((e) => e.item.id == fileId);
    if (index == -1) {
      return _jsonResponse(
        {'message': 'Файл не знайдено'},
        statusCode: 404,
      );
    }
    _files.removeAt(index);
    return _jsonResponse({
      'deletedId': fileId,
      'usedBytes': totalUsedBytes,
      'quotaBytes': ApiConstants.storageQuotaBytes,
    });
  }

  @override
  void close({bool force = false}) {}
}

class _CancelledSignal implements Exception {}