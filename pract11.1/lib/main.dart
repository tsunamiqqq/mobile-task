import 'package:flutter/material.dart';

import 'constants/api_constants.dart';
import 'screens/list_screen.dart';
import 'services/api_service.dart';

void main() {
  final apiService = ApiService();
  runApp(BlogPlatformApp(apiService: apiService));
}

class BlogPlatformApp extends StatelessWidget {
  final ApiService apiService;

  const BlogPlatformApp({super.key, required this.apiService});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: ApiConstants.appTitle,
      debugShowCheckedModeBanner: false,
      themeMode: ThemeMode.system,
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
      home: ListScreen(apiService: apiService),
    );
  }
}