import 'package:flutter_test/flutter_test.dart';
import 'package:product_catalog/database/catalog_database.dart';
import 'package:product_catalog/main.dart';
import 'package:product_catalog/repositories/catalog_repository.dart';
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
    final testDb = CatalogDatabase.forTesting(inMemoryDatabasePath);
    final repository = CatalogRepository(dbHelper: testDb);

    await tester.runAsync(() async {
      await testDb.database;
    });

    addTearDown(() async {
      await tester.runAsync(() async {
        await testDb.close();
      });
    });

    await tester.pumpWidget(ProductCatalogApp(repository: repository));
    await _pumpUntilFound(tester, find.text('Категорій поки що немає'));
    expect(find.text('Категорій поки що немає'), findsOneWidget);

    await tester.tap(find.text('Заповнити демо-даними'));
    await tester.pump();
    await _pumpUntilFound(tester, find.text('Електроніка'));

    expect(find.text('Електроніка'), findsOneWidget);
    expect(find.text('Побутова техніка'), findsOneWidget);
    expect(find.text('Продукти харчування'), findsOneWidget);

    await tester.tap(find.text('Продукти'));
    await tester.pumpAndSettle();
    expect(find.text('Бездротові навушники AirSound'), findsOneWidget);
    
    await tester.tap(find.text('Статистика'));
    await tester.pumpAndSettle();
    expect(find.text('Найдорожчий продукт у категорії'), findsOneWidget);
  });
}