import 'package:flutter/material.dart';
import 'models/user_settings.dart';
import 'services/preferences_manager.dart';
import 'screens/settings_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefsManager = await PreferencesManager.getInstance();
  runApp(UserSettingsApp(prefsManager: prefsManager));
}

class UserSettingsApp extends StatelessWidget {
  final PreferencesManager prefsManager;

  const UserSettingsApp({super.key, required this.prefsManager});

  ThemeMode _mapThemeMode(AppThemeMode mode) {
    switch (mode) {
      case AppThemeMode.light:
        return ThemeMode.light;
      case AppThemeMode.dark:
        return ThemeMode.dark;
      case AppThemeMode.system:
        return ThemeMode.system;
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<UserSettings>(
      valueListenable: prefsManager.settingsNotifier,
      builder: (context, settings, _) {
        final textScale = settings.fontSize / 16.0;

        return MaterialApp(
          title: 'Менеджер налаштувань',
          debugShowCheckedModeBanner: false,
          themeMode: _mapThemeMode(settings.themeMode),
          theme: ThemeData(
            colorScheme: ColorScheme.fromSeed(
              seedColor: Colors.indigo,
              brightness: Brightness.light,
            ),
            useMaterial3: true,
          ),
          darkTheme: ThemeData(
            colorScheme: ColorScheme.fromSeed(
              seedColor: Colors.indigo,
              brightness: Brightness.dark,
            ),
            useMaterial3: true,
          ),
          builder: (context, child) {
            return MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: TextScaler.linear(textScale),
              ),
              child: child!,
            );
          },
          home: SettingsScreen(prefsManager: prefsManager),
        );
      },
    );
  }
}