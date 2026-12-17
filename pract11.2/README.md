# Практична робота 11.2: Менеджер завантаження та скачування файлів
**Варіант 2:** File Upload/Download Manager
**Стек:** Flutter, `dio`, `pretty_dio_logger`, `provider`, `flutter_secure_storage`, `file_picker`  
**Платформи:** Flutter Web, Windows Desktop, Android, iOS  
**Дисципліна:** Програмування для мобільних платформ

## Опис проєкту

Кросплатформний Flutter-додаток **OceanDrive** у дизайні **Ocean Teal / Cloud Drive** для керування завантаженням, скачуванням і зберіганням файлів із використанням просунутих можливостей пакета `dio`: ланцюжка перехоплювачів, JWT-автентифікації з автоматичним оновленням токена при `401`, скасування запитів, відновлення скачування за діапазоном байтів та кешування відповідей.

Для автономної демонстрації на Web, Desktop та Mobile без зовнішнього бекенду до `DioClient` за замовчуванням підключено власний `MockFileServerAdapter`, який емулює повноцінний REST API. За потреби можна підключити реальний сервер через `--dart-define=USE_MOCK_SERVER=false --dart-define=API_BASE_URL=https://...`.

## Реалізована функціональність

1. **Налаштування `DioClient` та `Interceptors`**
   - `BaseOptions`: `connectTimeout: 10s`, `receiveTimeout: 10s`, `sendTimeout: 15s`, `validateStatus: (status) => status != null && status < 500`.
   - `AuthInterceptor`: автоматично додає `Authorization: Bearer <token>`, перехоплює `401`, оновлює пару токенів через `POST /auth/refresh`, зберігає нові токени у `TokenStorage` і прозоро повторює початковий запит.
   - `LoggingInterceptor` + `PrettyDioLogger`: логування запитів, відповідей і помилок у debug-режимі та живий журнал подій прямо в UI.
   - `ErrorInterceptor`: централізоване перетворення всіх `DioExceptionType` на зрозумілі повідомлення українською мовою.
   - `CacheInterceptor`: кешування `GET /files` з автоматичною інвалідацією після завантаження, перейменування або видалення файлів.
   - `CompressionInterceptor`: автоматична оптимізація метаданих та розміру зображень перед відправкою на `/upload` із відображенням відсотка економії.

2. **Автентифікація**
   - Вкладки "Вхід" та "Реєстрація" з валідацією полів і попередньо заповненими демо-даними.
   - Автоматичний вхід при старті, перевірка терміну дії JWT, вихід із очищенням захищеного сховища та кешу.
   - Кнопка швидкого тестування `401 > Refresh Token -> Retry` у верхній панелі та в журналі мережевих подій.

3. **Три вкладки у верхньому `TabBar`**
   - **Завантаження:** вибір одного або кількох файлів через `file_picker`, швидке додавання тестових PNG/PDF/TXT файлів в 1 клік, черга завантажень із круговим і лінійним індикатором прогресу та швидкістю передачі, індикатор стиснення зображень, скасування через `CancelToken`, імітація збою `503` і кнопка "Повторити".
   - **Скачування:** список віддалених файлів із `GET /files`, черга скачування, **Пауза** та **Продовжити** з точного байта, пакетне скачування всіх файлів, сповіщення `SnackBar` після завершення.
   - **Файли:** градієнтний Ocean Teal банер використання сховища, пошук і фільтрація за категоріями, попередній перегляд, діалог "Поділитися" з копіюванням посилання, перейменування і видалення з підтвердженням.

## Структура проєкту

```text
lib/
├── main.dart
├── core/
│   ├── constants/
│   │   └── api_constants.dart
│   ├── storage/
│   │   └── token_storage.dart
│   └── network/
│       ├── dio_client.dart
│       ├── mock_file_server_adapter.dart
│       ├── sample_bytes_generator.dart
│       └── interceptors/
│           ├── auth_interceptor.dart
│           ├── cache_interceptor.dart
│           ├── compression_interceptor.dart
│           ├── error_interceptor.dart
│           └── logging_interceptor.dart
├── features/
│   ├── auth/
│   │   ├── auth_provider.dart
│   │   └── login_screen.dart
│   └── main_feature/
│       ├── file_manager_provider.dart
│       └── screens/
│           ├── main_dashboard_screen.dart
│           ├── upload_tab.dart
│           ├── download_tab.dart
│           └── files_tab.dart
└── shared/
    ├── models/
    │   ├── auth_tokens.dart
    │   ├── file_item.dart
    │   ├── network_log_entry.dart
    │   └── transfer_task.dart
    └── widgets/
        ├── file_preview_dialog.dart
        ├── network_logs_sheet.dart
        ├── share_file_dialog.dart
        ├── storage_usage_banner.dart
        └── transfer_task_card.dart
```

## Запуск та перевірка

```bash
cd pract11.2
flutter pub get
dart analyze
flutter test
flutter build web
flutter run -d chrome
```

---

## 🤖 Декларація використання ШІ

- **Назва інструменту ШІ:** Gemini.
- **Мета використання:** допомога в проєктуванні архітектури `DioClient` та ланцюжка перехоплювачів, створенні автономного `MockFileServerAdapter` із підтримкою JWT refresh та HTTP Range resume, побудові UI в стилі Ocean Teal / Cloud Drive, написанні модульних і віджет-тестів та сценарію відеодемонстрації.
- **Текстовий запит (промпт):** створення Практичної роботи, на базі `dio`, `pretty_dio_logger`, `provider`, `flutter_secure_storage`, `file_picker` з окремим дизайном Ocean Teal / Cloud Drive.
- **Фрагменти, які увійшли до роботи:** мережевий шар, `TokenStorage`, провайдери стану, моделі, екрани вкладок, віджети попереднього перегляду/журналу логів.
- **Опис власного доопрацювання:** Доопрацьовано код, протестовано, розроблено тести, створено README.md.