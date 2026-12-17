import 'package:dio/dio.dart';

class ErrorInterceptor extends Interceptor {
  static String mapDioException(DioException error) {
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
        return 'Час очікування підключення вичерпано. Перевірте інтернет.';
      case DioExceptionType.sendTimeout:
        return 'Час відправки файлу вичерпано. Спробуйте повторити завантаження.';
      case DioExceptionType.receiveTimeout:
        return 'Сервер не відповів протягом 10 с. Спробуйте ще раз.';
      case DioExceptionType.transformTimeout:
        return 'Час обробки відповіді сервера вичерпано. Спробуйте ще раз.';
      case DioExceptionType.cancel:
        return 'Операцію скасовано користувачем.';
      case DioExceptionType.connectionError:
        return 'Немає підключення до сервера. Перевірте мережеве з\'єднання.';
      case DioExceptionType.badCertificate:
        return 'Помилка перевірки SSL-сертифіката сервера.';
      case DioExceptionType.badResponse:
        return _mapStatusCode(
          error.response?.statusCode,
          error.response?.data,
        );
      case DioExceptionType.unknown:
        final raw = error.message;
        if (raw != null && raw.trim().isNotEmpty) {
          return raw;
        }
        return 'Невідома мережева помилка. Спробуйте пізніше.';
    }
  }

  static String _mapStatusCode(int? statusCode, dynamic data) {
    final serverMessage = _extractServerMessage(data);
    if (serverMessage != null && serverMessage.isNotEmpty) {
      return serverMessage;
    }
    switch (statusCode) {
      case 400:
        return 'Некоректний запит до сервера.';
      case 401:
        return 'Потрібна авторизація або сесія завершилась.';
      case 403:
        return 'Доступ до ресурсу заборонено.';
      case 404:
        return 'Запитаний файл або ресурс не знайдено.';
      case 409:
        return 'Конфлікт даних: ресурс уже існує.';
      case 413:
        return 'Файл перевищує дозволений розмір сховища.';
      case 422:
        return 'Помилка валідації даних на сервері.';
      case 500:
        return 'Внутрішня помилка сервера.';
      case 502:
      case 503:
        return 'Сервер тимчасово недоступний ($statusCode). Натисніть "Повторити".';
      default:
        return 'Помилка HTTP (${statusCode ?? 'невідомо'}).';
    }
  }

  static String? _extractServerMessage(dynamic data) {
    if (data is Map<String, dynamic>) {
      final msg = data['message'] ?? data['error'];
      if (msg is String && msg.trim().isNotEmpty) {
        return msg.trim();
      }
    }
    return null;
  }

  static String extractMessage(Object error) {
    if (error is DioException) {
      final message = error.message;
      if (message != null && message.trim().isNotEmpty) {
        return message;
      }
      return mapDioException(error);
    }
    return error.toString();
  }

  @override
  void onResponse(Response<dynamic> response, ResponseInterceptorHandler handler) {
    final status = response.statusCode ?? 200;
    if (status >= 400) {
      final friendly = _mapStatusCode(status, response.data);
      handler.reject(
        DioException.badResponse(
          statusCode: status,
          requestOptions: response.requestOptions,
          response: response,
        ).copyWith(message: friendly),
        true,
      );
      return;
    }
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final friendly = mapDioException(err);
    handler.next(err.copyWith(message: friendly));
  }
}