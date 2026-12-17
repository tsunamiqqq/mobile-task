import 'package:flutter/material.dart';

import 'constants/app_constants.dart';
import 'database/catalog_database.dart';
import 'repositories/catalog_repository.dart';
import 'screens/home_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  CatalogDatabase.initializePlatformDatabaseFactory();

  final repository = CatalogRepository();
  runApp(ProductCatalogApp(repository: repository));
}

class ProductCatalogApp extends StatelessWidget {
  final CatalogRepository repository;

  const ProductCatalogApp({super.key, required this.repository});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppConstants.appTitle,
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
      home: HomeScreen(repository: repository),
    );
  }
}