import 'dart:convert';

enum AppThemeMode { light, dark, system }

class UserSettings {
  final String name;
  final String email;
  final int age;
  final DateTime registrationDate;

  final AppThemeMode themeMode;
  final double fontSize;
  final String language;
  final bool compactMode;

  final bool pushNotifications;
  final bool emailNotifications;
  final bool soundEnabled;
  final int reminderFrequency;

  final List<String> favoriteCategories;

  UserSettings({
    required this.name,
    required this.email,
    required this.age,
    required this.registrationDate,
    required this.themeMode,
    required this.fontSize,
    required this.language,
    required this.compactMode,
    required this.pushNotifications,
    required this.emailNotifications,
    required this.soundEnabled,
    required this.reminderFrequency,
    required this.favoriteCategories,
  });

  factory UserSettings.defaults() {
    return UserSettings(
      name: '',
      email: '',
      age: 18,
      registrationDate: DateTime.now(),
      themeMode: AppThemeMode.system,
      fontSize: 14.0,
      language: 'Українська',
      compactMode: false,
      pushNotifications: true,
      emailNotifications: false,
      soundEnabled: true,
      reminderFrequency: 4,
      favoriteCategories: [],
    );
  }

  UserSettings copyWith({
    String? name,
    String? email,
    int? age,
    DateTime? registrationDate,
    AppThemeMode? themeMode,
    double? fontSize,
    String? language,
    bool? compactMode,
    bool? pushNotifications,
    bool? emailNotifications,
    bool? soundEnabled,
    int? reminderFrequency,
    List<String>? favoriteCategories,
  }) {
    return UserSettings(
      name: name ?? this.name,
      email: email ?? this.email,
      age: age ?? this.age,
      registrationDate: registrationDate ?? this.registrationDate,
      themeMode: themeMode ?? this.themeMode,
      fontSize: fontSize ?? this.fontSize,
      language: language ?? this.language,
      compactMode: compactMode ?? this.compactMode,
      pushNotifications: pushNotifications ?? this.pushNotifications,
      emailNotifications: emailNotifications ?? this.emailNotifications,
      soundEnabled: soundEnabled ?? this.soundEnabled,
      reminderFrequency: reminderFrequency ?? this.reminderFrequency,
      favoriteCategories: favoriteCategories ?? this.favoriteCategories,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'profile': {
        'name': name,
        'email': email,
        'age': age,
        'registrationDate': registrationDate.toIso8601String(),
      },
      'ui': {
        'themeMode': themeMode.name,
        'fontSize': fontSize,
        'language': language,
        'compactMode': compactMode,
      },
      'notifications': {
        'push': pushNotifications,
        'email': emailNotifications,
        'sounds': soundEnabled,
        'reminderFrequencyHours': reminderFrequency,
      },
      'favoriteCategories': favoriteCategories,
    };
  }

  String toPrettyJson() {
    const encoder = JsonEncoder.withIndent('  ');
    return encoder.convert(toMap());
  }
}