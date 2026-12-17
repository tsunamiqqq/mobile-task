import 'package:flutter_test/flutter_test.dart';
import 'package:product_catalog/constants/db_constants.dart';
import 'package:product_catalog/database/catalog_database.dart';
import 'package:product_catalog/models/category.dart';
import 'package:product_catalog/models/product.dart';
import 'package:product_catalog/repositories/catalog_repository.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  late CatalogDatabase testDb;
  late CatalogRepository repository;

  setUp(() {
    testDb = CatalogDatabase.forTesting(inMemoryDatabasePath);
    repository = CatalogRepository(dbHelper: testDb);
  });

  tearDown(() async {
    await testDb.close();
  });

  test('БД створює таблиці, вмикає foreign_keys та індекс idx_categoryId', () async {
    final db = await testDb.database;

    final fkResult = await db.rawQuery('PRAGMA foreign_keys');
    expect(fkResult.first.values.first, 1);

    final indexRows = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type = 'index' AND name = ?",
      [DbConstants.idxProductCategoryId],
    );
    expect(indexRows.length, 1);
  });

  test('CRUD для категорій та перевірка UNIQUE обмеження назви', () async {
    final id = await repository.insertCategory(
      const Category(name: 'Електроніка', description: 'Гаджети'),
    );
    expect(id, greaterThan(0));

    final categories = await repository.getAllCategories();
    expect(categories.length, 1);
    expect(categories.first.name, 'Електроніка');

    await expectLater(
      repository.insertCategory(
        const Category(name: 'Електроніка', description: 'Дублікат'),
      ),
      throwsA(isA<CatalogException>()),
    );

    await repository.updateCategory(
      Category(id: id, name: 'Цифрова техніка', description: 'Оновлено'),
    );
    final updated = await repository.getAllCategories();
    expect(updated.first.name, 'Цифрова техніка');
  });

  test('ON DELETE CASCADE автоматично видаляє продукти при видаленні категорії', () async {
    final catId = await repository.insertCategory(
      const Category(name: 'Аудіо', description: 'Навушники та колонки'),
    );

    await repository.insertProduct(
      Product(
        name: 'Навушники Pro',
        price: 3500,
        categoryId: catId,
        stock: 10,
        createdAt: DateTime(2026, 12, 1),
      ),
    );
    await repository.insertProduct(
      Product(
        name: 'Колонка Mini',
        price: 1800,
        categoryId: catId,
        stock: 5,
        createdAt: DateTime(2026, 12, 2),
      ),
    );

    expect((await repository.getAllProducts()).length, 2);

    await repository.deleteCategory(catId);

    expect(await repository.getAllCategories(), isEmpty);
    expect(await repository.getAllProducts(), isEmpty);
  });

  test('JOIN-запити, агрегації COUNT / MAX / SUM, low-stock та оновлення цін', () async {
    final electronicsId = await repository.insertCategory(
      const Category(name: 'Електроніка', description: 'Техніка'),
    );
    final foodId = await repository.insertCategory(
      const Category(name: 'Продукти', description: 'Їжа та напої'),
    );
    await repository.insertCategory(
      const Category(name: 'Порожня категорія', description: 'Без товарів'),
    );

    await repository.insertProduct(
      Product(
        name: 'Смартфон',
        price: 20000,
        categoryId: electronicsId,
        stock: 2,
        createdAt: DateTime(2026, 12, 1),
      ),
    );
    await repository.insertProduct(
      Product(
        name: 'Кабель USB-C',
        price: 300,
        categoryId: electronicsId,
        stock: 15,
        createdAt: DateTime(2026, 12, 2),
      ),
    );
    await repository.insertProduct(
      Product(
        name: 'Кава 1кг',
        price: 800,
        categoryId: foodId,
        stock: 4,
        createdAt: DateTime(2026, 12, 3),
      ),
    );

    final withCategory = await repository.getProductsWithCategoryTyped();
    expect(withCategory.length, 3);
    final phoneRow = withCategory.firstWhere(
      (item) => item.product.name == 'Смартфон',
    );
    expect(phoneRow.categoryName, 'Електроніка');

    final categoriesWithCount = await repository.getCategoriesWithCountTyped();
    expect(categoriesWithCount.length, 3);
    final emptyCat = categoriesWithCount.firstWhere(
      (item) => item.category.name == 'Порожня категорія',
    );
    expect(emptyCat.productCount, 0);
    final electronicsCat = categoriesWithCount.firstWhere(
      (item) => item.category.name == 'Електроніка',
    );
    expect(electronicsCat.productCount, 2);

    final mostExpensive = await repository.getMostExpensiveByCategoryTyped();
    expect(mostExpensive.length, 2);
    expect(mostExpensive.first.categoryName, 'Електроніка');
    expect(mostExpensive.first.productName, 'Смартфон');
    expect(mostExpensive.first.maxPrice, 20000);

    final totalStockValue = await repository.getTotalStockValue();
    expect(totalStockValue, 47700.0);

    final lowStock = await repository.getLowStockProducts(5);
    expect(lowStock.length, 2);
    expect(lowStock.first.name, 'Смартфон');

    final updatedCount = await repository.updatePricesInCategory(
      electronicsId,
      1.10,
    );
    expect(updatedCount, 2);
    final electronicsProducts = await repository.getProductsByCategory(
      electronicsId,
    );
    final updatedPhone = electronicsProducts.firstWhere(
      (p) => p.name == 'Смартфон',
    );
    expect(updatedPhone.price, 22000.0);
  });
}