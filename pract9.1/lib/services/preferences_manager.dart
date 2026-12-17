import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_settings.dart';

class PreferencesManager {
  static PreferencesManager? _instance;
  static SharedPreferences? _prefs;

  static const String _keyName = 'profile_name';
  static const String _keyEmail = 'profile_email';
  static const String _keyAge = 'profile_age';
  static const String _keyRegDate = 'profile_reg_date';

  static const String _keyTheme = 'ui_theme';
  static const String _keyFontSize = 'ui_font_size';
  static const String _keyLanguage = 'ui_language';
  static const String _keyCompact = 'ui_compact';

  static const String _keyPush = 'notif_push';
  static const String _keyEmailNotif = 'notif_email';
  static const String _keySounds = 'notif_sounds';
  static const String _keyFrequency = 'notif_frequency';

  static const String _keyCategories = 'favorite_categories';

  final ValueNotifier<UserSettings> settingsNotifier =
      ValueNotifier(UserSettings.defaults());

  PreferencesManager._();

  static Future<PreferencesManager> getInstance() async {
    if (_instance == null) {
      _instance = PreferencesManager._();
      _prefs = await SharedPreferences.getInstance();
      await _instance!._initDefaultsIfFirstRun();
      _instance!.loadSettings();
    }
    return _instance!;
  }

  UserSettings get currentSettings => settingsNotifier.value;

  Future<void> _initDefaultsIfFirstRun() async {
    try {
      if (_prefs == null) return;
      if (!_prefs!.containsKey(_keyRegDate)) {
        final defaults = UserSettings.defaults();
        await saveAllSettings(defaults);
      }
    } catch (e) {
      debugPrint('Помилка ініціалізації налаштувань: $e');
    }
  }

  UserSettings loadSettings() {
    try {
      final defaults = UserSettings.defaults();
      if (_prefs == null) return defaults;

      final themeStr = _prefs!.getString(_keyTheme) ?? defaults.themeMode.name;
      final themeMode = AppThemeMode.values.firstWhere(
        (e) => e.name == themeStr,
        orElse: () => AppThemeMode.system,
      );

      final regDateStr = _prefs!.getString(_keyRegDate);
      final regDate = regDateStr != null
          ? DateTime.tryParse(regDateStr) ?? defaults.registrationDate
          : defaults.registrationDate;

      final loaded = UserSettings(
        name: _prefs!.getString(_keyName) ?? defaults.name,
        email: _prefs!.getString(_keyEmail) ?? defaults.email,
        age: _prefs!.getInt(_keyAge) ?? defaults.age,
        registrationDate: regDate,
        themeMode: themeMode,
        fontSize: _prefs!.getDouble(_keyFontSize) ?? defaults.fontSize,
        language: _prefs!.getString(_keyLanguage) ?? defaults.language,
        compactMode: _prefs!.getBool(_keyCompact) ?? defaults.compactMode,
        pushNotifications:
            _prefs!.getBool(_keyPush) ?? defaults.pushNotifications,
        emailNotifications:
            _prefs!.getBool(_keyEmailNotif) ?? defaults.emailNotifications,
        soundEnabled: _prefs!.getBool(_keySounds) ?? defaults.soundEnabled,
        reminderFrequency:
            _prefs!.getInt(_keyFrequency) ?? defaults.reminderFrequency,
        favoriteCategories:
            _prefs!.getStringList(_keyCategories) ?? defaults.favoriteCategories,
      );

      settingsNotifier.value = loaded;
      return loaded;
    } catch (e) {
      debugPrint('Помилка зчитування налаштувань: $e');
      return UserSettings.defaults();
    }
  }

  Future<bool> saveAllSettings(UserSettings settings) async {
    try {
      if (_prefs == null) return false;
      await _prefs!.setString(_keyName, settings.name);
      await _prefs!.setString(_keyEmail, settings.email);
      await _prefs!.setInt(_keyAge, settings.age);
      await _prefs!.setString(
          _keyRegDate, settings.registrationDate.toIso8601String());

      await _prefs!.setString(_keyTheme, settings.themeMode.name);
      await _prefs!.setDouble(_keyFontSize, settings.fontSize);
      await _prefs!.setString(_keyLanguage, settings.language);
      await _prefs!.setBool(_keyCompact, settings.compactMode);

      await _prefs!.setBool(_keyPush, settings.pushNotifications);
      await _prefs!.setBool(_keyEmailNotif, settings.emailNotifications);
      await _prefs!.setBool(_keySounds, settings.soundEnabled);
      await _prefs!.setInt(_keyFrequency, settings.reminderFrequency);

      await _prefs!.setStringList(_keyCategories, settings.favoriteCategories);

      settingsNotifier.value = settings;
      return true;
    } catch (e) {
      debugPrint('Помилка збереження налаштувань: $e');
      return false;
    }
  }

  Future<bool> updateSettings(UserSettings updated) async {
    return await saveAllSettings(updated);
  }

  Future<bool> resetToDefaults() async {
    try {
      if (_prefs == null) return false;
      await _prefs!.remove(_keyName);
      await _prefs!.remove(_keyEmail);
      await _prefs!.remove(_keyAge);
      await _prefs!.remove(_keyRegDate);
      await _prefs!.remove(_keyTheme);
      await _prefs!.remove(_keyFontSize);
      await _prefs!.remove(_keyLanguage);
      await _prefs!.remove(_keyCompact);
      await _prefs!.remove(_keyPush);
      await _prefs!.remove(_keyEmailNotif);
      await _prefs!.remove(_keySounds);
      await _prefs!.remove(_keyFrequency);
      await _prefs!.remove(_keyCategories);

      final defaults = UserSettings.defaults();
      return await saveAllSettings(defaults);
    } catch (e) {
      debugPrint('Помилка скидання налаштувань: $e');
      return false;
    }
  }
}