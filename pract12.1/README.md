# Практична робота 12.1 - Варіант 6: Геймдізайн / RPG

Проєкт `rpg_unit_tests` демонструє модульне тестування бізнес-логіки RPG-гри на Flutter/Dart із використанням детермінованої генерації випадкових чисел, мокування залежностей через `mocktail`, перевірки граничних випадків та інтерактивної демо-арени в темі **Dark Fantasy RPG**.

---

## Структура проєкту

```text
pract12.1/
├── lib/
│   ├── main.dart
│   ├── models/
│   │   ├── character.dart
│   │   └── battle_effect.dart
│   ├── repositories/
│   │   └── game_database.dart
│   └── services/
│       ├── battle_system.dart
│       └── character_progression.dart
└── test/
    └── unit/
        ├── models/
        │   └── character_test.dart
        ├── services/
        │   ├── battle_system_test.dart
        │   └── character_progression_test.dart
        └── utils/
            └── edge_cases_test.dart
```

---

## Реалізована бізнес-логіка

- **Моделі**:
  - `Character`: містить `id`, `name`, `level`, `hp`, `maxHp`, `attack`, `defense`, `xp`, обчислювану властивість `isAlive => hp > 0`, серіалізацію `fromJson` / `toJson`, імутабельне копіювання `copyWith` та порівняння за значенням.
  - `BattleEffect` і `Skill`.
- **Репозиторій**:
  - Абстрактний клас `GameDatabase` дозволяє повністю ізолювати `CharacterProgression` у тестах за допомогою `MockGameDatabase`.
  - `LocalGameDatabase` забезпечує стандартну таблицю XP та 7 українських RPG-навичок для запуску демо-інтерфейсу.
- **Бойова система**:
  - `calculateDamage(attacker, defender)` приймає `Random?` у конструкторі, гарантує мінімальну шкоду `1` для живих бійців і повертає `0`, якщо нападник або ціль вже повалені.
  - `applyEffect(character, effect)` підтримує отруту, зцілення та підсилення атаки; при від'ємній силі викидає `ArgumentError`.
  - `determineWinner(c1, c2)` визначає переможця або повертає `null` за нічиєї / незавершеного бою.
  - `calculateExpGain(winner, loser)` масштабує отриманий досвід залежно від різниці рівнів.
- **Прогресія персонажа**:
  - `calculateLevelUp(currentXp, xpTable)` та `calculateLevelForXp(currentXp)` обчислюють досягнутий рівень з урахуванням `maxLevel`, порожньої таблиці та від'ємного XP.
  - `applyLevelUpBonus(character)` підвищує рівень, збільшує `maxHp`, повністю відновлює `hp`, додає атаку та захист.
  - `getAvailableSkills(character)` фільтрує навички за умовою `requiredLevel <= character.level`.
  - `awardExperienceAndSave(character, gainedXp)` нараховує XP, застосовує всі досягнуті рівні та викликає `database.saveCharacter(...)`.

---

## Демонстраційний інтерфейс

Інтерактивний екран у `lib/main.dart` використовує тему темного фентезі:
- Темно-сланцевий фон, поверхні карток, акцентний бурштиново-золотий.
- Смарагдові індикатори `HP`, фіолетово-бірюзовий градієнт `XP`, багряні підсвітки завданої шкоди.
- Картки героя та ворога з золотими/багряними рамками, панеллю відкритих і заблокованих навичок, кнопками дій та моноширинним журналом бою.

---

## Як запустити тести та застосунок

```bash
cd pract12.1
flutter pub get
dart analyze
flutter test --coverage
```

Запуск веб-версії демо:

```bash
cd pract12.1
flutter run -d chrome
```

Збірка релізної веб-версії:

```bash
cd pract12.1
flutter build web
```

---

## Результати тестування та покриття коду

- **Статичний аналіз**: `No issues found!`.
- **Кількість unit-тестів**: **49 тестів**.
- **Покриття бізнес-логіки за `coverage/lcov.info`**: **100.0%**.

| Файл | Покрито рядків | Усього рядків | Покриття |
| --- | ---: | ---: | ---: |
| `lib/models/battle_effect.dart` | 39 | 39 | 100.0% |
| `lib/models/character.dart` | 54 | 54 | 100.0% |
| `lib/repositories/game_database.dart` | 7 | 7 | 100.0% |
| `lib/services/battle_system.dart` | 31 | 31 | 100.0% |
| `lib/services/character_progression.dart` | 32 | 32 | 100.0% |
| **Разом** | **163** | **163** | **100.0%** |

---

## 🤖 Декларація використання ШІ

У межах виконання практичної роботи 12.1, Google Gemini використовувалися як допоміжний асистент для:
1. Проєктування чистої архітектури RPG-моделей, бойової системи та системи прогресії з можливістю ін'єкції залежностей.
2. Створення набору з 49 модульних тестів за патерном Arrange-Act-Assert із використанням `mocktail` та перевіркою граничних випадків.
3. Оформлення інтерфейсу демонстраційної Dark Fantasy RPG арени.

Весь згенерований код перевірено локально командами `dart analyze`, `flutter test --coverage` та `flutter build web`; отримано 0 зауважень аналізатора, 49/49 пройдених тестів і 100% покриття рядків бізнес-логіки.