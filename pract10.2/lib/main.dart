import 'package:flutter/material.dart';

import 'constants/app_constants.dart';
import 'database/orders_database.dart';
import 'repositories/order_service.dart';
import 'screens/home_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  OrdersDatabase.initializePlatformDatabaseFactory();

  final orderService = OrderService();
  runApp(OrderSystemApp(orderService: orderService));
}

class OrderSystemApp extends StatelessWidget {
  final OrderService orderService;

  const OrderSystemApp({super.key, required this.orderService});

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
      home: HomeScreen(orderService: orderService),
    );
  }
}
