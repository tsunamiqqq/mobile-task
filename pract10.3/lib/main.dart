import 'package:flutter/material.dart';

import 'constants/app_constants.dart';
import 'database/audit_database.dart';
import 'repositories/audit_log_repository.dart';
import 'repositories/data_repository.dart';
import 'screens/home_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  AuditDatabase.initializePlatformDatabaseFactory();

  final dataRepository = DataRepository();
  final auditLogRepository = AuditLogRepository();

  runApp(
    AuditLogSystemApp(
      dataRepository: dataRepository,
      auditLogRepository: auditLogRepository,
    ),
  );
}

class AuditLogSystemApp extends StatelessWidget {
  final DataRepository dataRepository;
  final AuditLogRepository auditLogRepository;

  const AuditLogSystemApp({
    super.key,
    required this.dataRepository,
    required this.auditLogRepository,
  });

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
      home: HomeScreen(
        dataRepository: dataRepository,
        auditLogRepository: auditLogRepository,
      ),
    );
  }
}