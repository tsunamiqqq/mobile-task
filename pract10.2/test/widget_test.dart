import 'package:flutter_test/flutter_test.dart';
import 'package:order_system/database/orders_database.dart';
import 'package:order_system/main.dart';
import 'package:order_system/repositories/order_service.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

Future<void> _pumpUntilFound(
  WidgetTester tester,
  Finder finder, {
  Duration timeout = const Duration(seconds: 5),
}) async {
  final deadline = DateTime.now().add(timeout);
  while (DateTime.now().isBefore(deadline)) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 40)),
    );
    await tester.pump();
    if (finder.evaluate().isNotEmpty) {
      return;
    }
  }
}

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  testWidgets('Завантаження додатку та заповнення демо-даними', (tester) async {
    final testDb = OrdersDatabase.forTesting(inMemoryDatabasePath);
    final service = OrderService(db: testDb);

    await tester.runAsync(() async {
      await testDb.database;
    });

    addTearDown(() async {
      await tester.runAsync(() async {
        await testDb.close();
      });
    });

    await tester.pumpWidget(OrderSystemApp(orderService: service));
    await _pumpUntilFound(tester, find.text('Замовлень поки що немає'));
    expect(find.text('Замовлень поки що немає'), findsOneWidget);

    await tester.tap(find.text('Заповнити демо-даними'));
    await tester.pump();
    await _pumpUntilFound(tester, find.text('Замовлення #1'));

    expect(find.text('Замовлення #1'), findsOneWidget);

    await tester.tap(find.text('Товари'));
    await tester.pumpAndSettle();
    expect(find.text('USB-C Хаб 7-в-1'), findsOneWidget);

    await tester.tap(find.text('Статистика'));
    await tester.pumpAndSettle();
    expect(find.text('Найпопулярніші товари'), findsOneWidget);
  });
}
