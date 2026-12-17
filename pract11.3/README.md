# Соціальна мережа - Практична робота 11.3

Клієнтський Flutter-застосунок міні-соціальної мережі, побудований на базі **DummyJSON REST API** за принципами **Clean Architecture** із повним циклом JWT-авторизації, Dio-інтерцепторами, локальним кешуванням у **Hive** та підтримкою офлайн-режиму.

Інтерфейс оформлено в темі **Warm Coral / Rose Social Feed**.

## Основні можливості

- **Авторизація та керування сесією**:
  - Вхід через `POST /auth/login` із попередньо заповненим демо-акаунтом.
  - Безпечне збереження `access_token` та `refresh_token` у `FlutterSecureStorage`.
  - Автоматичний вхід при повторному запуску через `GET /auth/me`.
  - Автоматичне прикріплення заголовка `Authorization: Bearer <token>` та прозоре оновлення токена на `401 Unauthorized` через `POST /auth/refresh` у `AuthInterceptor`.
  - Ручне оновлення токена та безпечний вихід із очищенням токенів і локального кешу.
- **Стрічка постів та пагінація**:
  - Завантаження стрічки через `GET /posts?limit=15&skip=...` із нескінченним прокручуванням і кнопкою довантаження.
  - Pull-to-refresh з автоматичним оновленням кешу у Hive.
  - Локальні інтерактивні реакції без перезавантаження екрана.
- **Пошук публікацій**:
  - Пошук через `GET /posts/search?q=...` із debounce-затримкою та швидкими фільтрами-тегами.
  - В офлайн-режимі пошук автоматично працює по збереженому кешу Hive.
- **Деталі поста та коментарі**:
  - Перегляд повного тексту публікації та коментарів.
  - Додавання нового коментаря через `POST /comments/add` із миттєвим відображенням та кешуванням.
- **Створення нового поста**:
  - Форма створення публікації з валідацією та вибором тегів.
- **Профіль користувача**:
  - Шапка профілю з рожево-помаранчевим градієнтним банером, аватаром і статистикою.
  - Список власних публікацій.
- **Офлайн-режим та кешування**:
  - Моніторинг мережі через `connectivity_plus` v6 + кнопка перемикання тестового офлайн-режиму прямо в `AppBar`.
  - Банер офлайн-статусу з часом останнього оновлення кешу Hive.

## Архітектура проєкту

```text
lib/
├── main.dart
├── core/
│   ├── error/
│   │   └── app_exception.dart
│   ├── network/
│   │   ├── api_endpoints.dart
│   │   ├── dio_client.dart
│   │   └── interceptors/
│   │       ├── auth_interceptor.dart
│   │       ├── logging_interceptor.dart
│   │       └── retry_interceptor.dart
│   └── storage/
│       ├── cache_service.dart
│       └── token_storage.dart
├── features/
│   ├── auth/
│   │   ├── data/
│   │   │   ├── auth_repository.dart
│   │   │   └── user_model.dart
│   │   ├── domain/
│   │   │   └── auth_provider.dart
│   │   └── presentation/
│   │       └── login_screen.dart
│   └── posts/
│       ├── data/
│       │   ├── comment_model.dart
│       │   ├── post_model.dart
│       │   └── posts_repository.dart
│       ├── domain/
│       │   └── posts_provider.dart
│       └── presentation/
│           ├── create_post_screen.dart
│           ├── feed_tab.dart
│           ├── home_screen.dart
│           ├── post_detail_screen.dart
│           ├── profile_tab.dart
│           └── search_tab.dart
└── shared/
    └── widgets/
        ├── error_view.dart
        ├── offline_banner.dart
        └── post_card.dart
```

## Використані пакети

- `dio` - HTTP-клієнт з інтерцепторами та таймаутами
- `pretty_dio_logger` - форматоване логування мережевих запитів у debug-режимі
- `provider` - керування станом (`AuthProvider`, `PostsProvider`)
- `hive_flutter` - локальне key-value кешування постів, коментарів та профілю
- `flutter_secure_storage` - захищене зберігання токенів авторизації
- `connectivity_plus` - відстеження стану мережевого підключення

## Запуск та перевірка

### Встановлення залежностей

```bash
cd pract11.3
flutter pub get
```

### Запуск застосунку

- **Web**:
  ```bash
  flutter run -d chrome
  ```
- **Windows Desktop**:
  ```bash
  flutter run -d windows
  ```
- **Android / iOS**:
  ```bash
  flutter run
  ```

### Демо-дані для входу

- Логін: `maks`
- Пароль: `maximka123`

### Статичний аналіз, тести та збірка Web

```bash
dart analyze
flutter test
flutter build web
```

## 🤖 Декларація використання ШІ

Під час виконання практичної роботи інструменти штучного інтелекту використовувалися як допоміжний асистент для проєктування структури Clean Architecture, генерації шаблонного коду мережевих інтерцепторі, налаштування тестів із мок-адаптерами Dio та оформлення документації. Усі ключові архітектурні рішення, логіка взаємодії з DummyJSON API, кешування в Hive, офлайн-сценарії та тестування створено, перевірено, проаналізовано та протестовано вручну.