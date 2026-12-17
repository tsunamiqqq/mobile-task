import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'providers/movie_provider.dart';
import 'screens/catalog_screen.dart';

void main() {
  runApp(const MovieCatalogApp());
}

class MovieCatalogApp extends StatelessWidget {
  final MovieProvider? provider;

  const MovieCatalogApp({super.key, this.provider});

  ThemeData _buildCinemaDarkTheme() {
    const background = Color(0xFF121016);
    const cardSurface = Color(0xFF1E1B24);
    const crimson = Color(0xFFE11D48);
    const gold = Color(0xFFFBBF24);

    final colorScheme = ColorScheme.fromSeed(
      seedColor: crimson,
      brightness: Brightness.dark,
      primary: crimson,
      secondary: gold,
      surface: cardSurface,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: background,
      cardColor: cardSurface,
      appBarTheme: const AppBarTheme(
        backgroundColor: background,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: const Color(0xFF282334),
        contentTextStyle: const TextStyle(color: Colors.white),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: const Color(0xFF1A1721),
        labelTextStyle: WidgetStateProperty.resolveWith<TextStyle>((states) {
          if (states.contains(WidgetState.selected)) {
            return const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
              fontSize: 12,
            );
          }
          return TextStyle(
            color: Colors.white.withValues(alpha: 0.65),
            fontSize: 12,
          );
        }),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = MaterialApp(
      title: 'КіноКаталог',
      debugShowCheckedModeBanner: false,
      themeMode: ThemeMode.dark,
      theme: _buildCinemaDarkTheme(),
      darkTheme: _buildCinemaDarkTheme(),
      home: const CatalogScreen(),
    );

    if (provider != null) {
      return ChangeNotifierProvider<MovieProvider>.value(
        value: provider!,
        child: app,
      );
    }

    return ChangeNotifierProvider<MovieProvider>(
      create: (_) => MovieProvider(),
      child: app,
    );
  }
}