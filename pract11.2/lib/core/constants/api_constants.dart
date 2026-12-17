import 'package:flutter/material.dart';

abstract final class ApiConstants {
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://cloud.filemanager.local/api/v1',
  );

  static const bool useMockServer = bool.fromEnvironment(
    'USE_MOCK_SERVER',
    defaultValue: true,
  );

  static const Duration connectTimeout = Duration(seconds: 10);
  static const Duration receiveTimeout = Duration(seconds: 10);
  static const Duration sendTimeout = Duration(seconds: 15);

  static const String loginEndpoint = '/auth/login';
  static const String registerEndpoint = '/auth/register';
  static const String refreshEndpoint = '/auth/refresh';
  static const String expireTokenEndpoint = '/auth/expire-token';
  static const String filesEndpoint = '/files';
  static const String uploadEndpoint = '/upload';
  static const String downloadEndpoint = '/download';

  static const int storageQuotaBytes = 100 * 1024 * 1024;
  static const int transferChunkBytes = 16 * 1024;

  static const String demoEmail = 'maks@gmail.com';
  static const String demoPassword = 'maksik123';
  static const String demoUserName = 'Кононенко Максим';

  static const String appTitle = 'Хмарний файловий менеджер';

  static const Color tealSeed = Color(0xFF00796B);
  static const Color tealDeep = Color(0xFF004D40);
  static const Color tealMid = Color(0xFF00897B);
  static const Color tealAccent = Color(0xFF26A69A);
  static const Color lightSurface = Color(0xFFF2F7F7);
}
