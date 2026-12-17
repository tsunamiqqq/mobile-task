import 'package:dio/dio.dart';

class AppException implements Exception {
  final String message;
  final int? statusCode;
  final bool isNetworkError;

  const AppException(
    this.message, {
    this.statusCode,
    this.isNetworkError = false,
  });

  factory AppException.fromDioException(DioException error) {
    final status = error.response?.statusCode;
    final data = error.response?.data;
    String? serverMessage;
    if (data is Map<String, dynamic>) {
      final raw = data['message'];
      if (raw is String && raw.trim().isNotEmpty) {
        serverMessage = raw.trim();
      }
    }

    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.transformTimeout:
        return const AppException(
          'Час очікування відповіді сервера вичерпано. Перевірте інтернет-з\'єднання.',
          isNetworkError: true,
        );
      case DioExceptionType.connectionError:
        return const AppException(
          'Немає з\'єднання з сервером. Перевірте мережу або увімкніть офлайн-режим.',
          isNetworkError: true,
        );
      case DioExceptionType.cancel:
        return const AppException('Запит було скасовано.');
      case DioExceptionType.badResponse:
        if (status == 400) {
          return AppException(
            serverMessage ?? 'Некоректні дані запиту. Перевірте введені поля.',
            statusCode: 400,
          );
        }
        if (status == 401) {
          return const AppException(
            'Сесія завершилась або дані для входу невірні. Увійдіть повторно.',
            statusCode: 401,
          );
        }
        if (status == 403) {
          return const AppException(
            'Недостатньо прав для виконання цієї дії.',
            statusCode: 403,
          );
        }
        if (status == 404) {
          return const AppException(
            'Запитаний ресурс не знайдено.',
            statusCode: 404,
          );
        }
        if (status != null && status >= 500) {
          return AppException(
            'Сервер тимчасово недоступний (код $status). Спробуйте пізніше.',
            statusCode: status,
          );
        }
        return AppException(
          serverMessage ?? 'Помилка сервера (код ${status ?? "невідомий"}).',
          statusCode: status,
        );
      case DioExceptionType.badCertificate:
        return const AppException(
          'Помилка перевірки SSL-сертифіката.',
          isNetworkError: true,
        );
      case DioExceptionType.unknown:
        return AppException(
          serverMessage ?? 'Не вдалося виконати запит. Перевірте підключення до мережі.',
          statusCode: status,
          isNetworkError: true,
        );
    }
  }

  @override
  String toString() => message;
}