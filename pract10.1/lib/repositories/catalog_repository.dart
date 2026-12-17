import 'package:flutter/foundation.dart' show debugPrint;
import 'package:sqflite/sqflite.dart';

import '../constants/db_constants.dart';
import '../database/catalog_database.dart';
import '../models/category.dart';
import '../models/product.dart';

class CatalogException implements Exception {
  final String message;

  const CatalogException(this.message);

  @override
  String toString() => message;
}

class CatalogRepository {
  final CatalogDatabase _dbHelper;

  CatalogRepository({CatalogDatabase? dbHelper})
      : _dbHelper = dbHelper ?? CatalogDatabase.instance;

  Future<int> insertCategory(Category category) async {
    try {
      final db = await _dbHelper.database;
      return await db.insert(
        DbConstants.tableCategories,
        category.toMap(),
        conflictAlgorithm: ConflictAlgorithm.abort,
      );
    } on DatabaseException catch (e) {
      if (e.isUniqueConstraintError()) {
        throw CatalogException(
          'Категорія з назвою "${category.name}" вже існує.',
        );
      }
      debugPrint('insertCategory error: $e');
      throw const CatalogException('Не вдалося додати категорію.');
    } catch (e) {
      debugPrint('insertCategory unexpected error: $e');
      throw const CatalogException('Помилка під час додавання категорії.');
    }
  }

  Future<List<Category>> getAllCategories() async {
    try {
      final db = await _dbHelper.database;
      final maps = await db.query(
        DbConstants.tableCategories,
        orderBy: '${DbConstants.colCategoryName} ASC',
      );
      return maps.map(Category.fromMap).toList();
    } catch (e) {
      debugPrint('getAllCategories error: $e');
      throw const CatalogException('Не вдалося завантажити категорії.');
    }
  }

  Future<int> updateCategory(Category category) async {
    if (category.id == null) {
      throw const CatalogException('Неможливо оновити категорію без ID.');
    }
    try {
      final db = await _dbHelper.database;
      return await db.update(
        DbConstants.tableCategories,
        category.toMap(),
        where: '${DbConstants.colCategoryId} = ?',
        whereArgs: [category.id],
      );
    } on DatabaseException catch (e) {
      if (e.isUniqueConstraintError()) {
        throw CatalogException(
          'Категорія з назвою "${category.name}" вже існує.',
        );
      }
      debugPrint('updateCategory error: $e');
      throw const CatalogException('Не вдалося оновити категорію.');
    } catch (e) {
      debugPrint('updateCategory unexpected error: $e');
      throw const CatalogException('Помилка під час оновлення категорії.');
    }
  }

  Future<int> deleteCategory(int id) async {
    try {
      final db = await _dbHelper.database;
      return await db.delete(
        DbConstants.tableCategories,
        where: '${DbConstants.colCategoryId} = ?',
        whereArgs: [id],
      );
    } catch (e) {
      debugPrint('deleteCategory error: $e');
      throw const CatalogException('Не вдалося видалити категорію.');
    }
  }

  Future<int> insertProduct(Product product) async {
    try {
      final db = await _dbHelper.database;
      return await db.insert(
        DbConstants.tableProducts,
        product.toMap(),
      );
    } on DatabaseException catch (e) {
      if (e.getResultCode() == 787 ||
          e.toString().contains('FOREIGN KEY constraint failed')) {
        throw const CatalogException(
          'Обрана категорія не існує. Оновіть список категорій.',
        );
      }
      debugPrint('insertProduct error: $e');
      throw const CatalogException('Не вдалося додати продукт.');
    } catch (e) {
      debugPrint('insertProduct unexpected error: $e');
      throw const CatalogException('Помилка під час додавання продукту.');
    }
  }

  Future<List<Product>> getAllProducts() async {
    try {
      final db = await _dbHelper.database;
      final maps = await db.query(
        DbConstants.tableProducts,
        orderBy: '${DbConstants.colProductName} ASC',
      );
      return maps.map(Product.fromMap).toList();
    } catch (e) {
      debugPrint('getAllProducts error: $e');
      throw const CatalogException('Не вдалося завантажити продукти.');
    }
  }

  Future<List<Product>> getProductsByCategory(int categoryId) async {
    try {
      final db = await _dbHelper.database;
      final maps = await db.query(
        DbConstants.tableProducts,
        where: '${DbConstants.colProductCategoryId} = ?',
        whereArgs: [categoryId],
        orderBy: '${DbConstants.colProductName} ASC',
      );
      return maps.map(Product.fromMap).toList();
    } catch (e) {
      debugPrint('getProductsByCategory error: $e');
      throw const CatalogException(
        'Не вдалося завантажити продукти цієї категорії.',
      );
    }
  }

  Future<int> updateProduct(Product product) async {
    if (product.id == null) {
      throw const CatalogException('Неможливо оновити продукт без ID.');
    }
    try {
      final db = await _dbHelper.database;
      return await db.update(
        DbConstants.tableProducts,
        product.toMap(),
        where: '${DbConstants.colProductId} = ?',
        whereArgs: [product.id],
      );
    } catch (e) {
      debugPrint('updateProduct error: $e');
      throw const CatalogException('Не вдалося оновити продукт.');
    }
  }

  Future<int> deleteProduct(int id) async {
    try {
      final db = await _dbHelper.database;
      return await db.delete(
        DbConstants.tableProducts,
        where: '${DbConstants.colProductId} = ?',
        whereArgs: [id],
      );
    } catch (e) {
      debugPrint('deleteProduct error: $e');
      throw const CatalogException('Не вдалося видалити продукт.');
    }
  }

  Future<List<Map<String, dynamic>>> getProductsWithCategory({
    String? searchQuery,
    int? categoryId,
  }) async {
    try {
      final db = await _dbHelper.database;
      final whereClauses = <String>[];
      final whereArgs = <Object>[];

      if (categoryId != null) {
        whereClauses.add('p.${DbConstants.colProductCategoryId} = ?');
        whereArgs.add(categoryId);
      }

      final trimmedQuery = searchQuery?.trim();
      if (trimmedQuery != null && trimmedQuery.isNotEmpty) {
        whereClauses.add(
          'LOWER(p.${DbConstants.colProductName}) LIKE ? OR LOWER(c.${DbConstants.colCategoryName}) LIKE ?',
        );
        final pattern = '%${trimmedQuery.toLowerCase()}%';
        whereArgs.addAll([pattern, pattern]);
      }

      final whereSql =
          whereClauses.isEmpty ? '' : 'WHERE ${whereClauses.join(' AND ')}';

      return await db.rawQuery('''
        SELECT p.*, c.${DbConstants.colCategoryName} AS ${DbConstants.aliasCategoryName}
        FROM ${DbConstants.tableProducts} p
        INNER JOIN ${DbConstants.tableCategories} c
          ON p.${DbConstants.colProductCategoryId} = c.${DbConstants.colCategoryId}
        $whereSql
        ORDER BY p.${DbConstants.colProductName} ASC
      ''', whereArgs);
    } catch (e) {
      debugPrint('getProductsWithCategory error: $e');
      throw const CatalogException(
        'Не вдалося виконати JOIN-запит продуктів із категоріями.',
      );
    }
  }

  Future<List<ProductWithCategory>> getProductsWithCategoryTyped({
    String? searchQuery,
    int? categoryId,
  }) async {
    final rows = await getProductsWithCategory(
      searchQuery: searchQuery,
      categoryId: categoryId,
    );
    return rows.map(ProductWithCategory.fromMap).toList();
  }

  Future<List<Map<String, dynamic>>> getCategoriesWithCount() async {
    try {
      final db = await _dbHelper.database;
      return await db.rawQuery('''
        SELECT c.*, COUNT(p.${DbConstants.colProductId}) AS ${DbConstants.aliasProductCount}
        FROM ${DbConstants.tableCategories} c
        LEFT JOIN ${DbConstants.tableProducts} p
          ON c.${DbConstants.colCategoryId} = p.${DbConstants.colProductCategoryId}
        GROUP BY c.${DbConstants.colCategoryId}
        ORDER BY c.${DbConstants.colCategoryName} ASC
      ''');
    } catch (e) {
      debugPrint('getCategoriesWithCount error: $e');
      throw const CatalogException(
        'Не вдалося підрахувати кількість продуктів у категоріях.',
      );
    }
  }

  Future<List<CategoryWithCount>> getCategoriesWithCountTyped() async {
    final rows = await getCategoriesWithCount();
    return rows.map(CategoryWithCount.fromMap).toList();
  }

  Future<List<Map<String, dynamic>>> getMostExpensiveByCategory() async {
    try {
      final db = await _dbHelper.database;
      return await db.rawQuery('''
        SELECT
          c.${DbConstants.colCategoryName} AS ${DbConstants.aliasCategoryName},
          p.${DbConstants.colProductName},
          MAX(p.${DbConstants.colProductPrice}) AS ${DbConstants.aliasMaxPrice}
        FROM ${DbConstants.tableCategories} c
        INNER JOIN ${DbConstants.tableProducts} p
          ON c.${DbConstants.colCategoryId} = p.${DbConstants.colProductCategoryId}
        GROUP BY c.${DbConstants.colCategoryId}
        ORDER BY ${DbConstants.aliasMaxPrice} DESC
      ''');
    } catch (e) {
      debugPrint('getMostExpensiveByCategory error: $e');
      throw const CatalogException(
        'Не вдалося отримати найдорожчі продукти за категоріями.',
      );
    }
  }

  Future<List<CategoryMaxPrice>> getMostExpensiveByCategoryTyped() async {
    final rows = await getMostExpensiveByCategory();
    return rows.map(CategoryMaxPrice.fromMap).toList();
  }

  Future<double> getTotalStockValue() async {
    try {
      final db = await _dbHelper.database;
      final result = await db.rawQuery('''
        SELECT SUM(${DbConstants.colProductPrice} * ${DbConstants.colProductStock})
          AS ${DbConstants.aliasTotalValue}
        FROM ${DbConstants.tableProducts}
      ''');
      return (result.first[DbConstants.aliasTotalValue] as num?)?.toDouble() ??
          0.0;
    } catch (e) {
      debugPrint('getTotalStockValue error: $e');
      throw const CatalogException(
        'Не вдалося обчислити загальну вартість складу.',
      );
    }
  }

  Future<List<Product>> getLowStockProducts(int threshold) async {
    try {
      final db = await _dbHelper.database;
      final maps = await db.query(
        DbConstants.tableProducts,
        where: '${DbConstants.colProductStock} < ?',
        whereArgs: [threshold],
        orderBy: '${DbConstants.colProductStock} ASC',
      );
      return maps.map(Product.fromMap).toList();
    } catch (e) {
      debugPrint('getLowStockProducts error: $e');
      throw const CatalogException(
        'Не вдалося отримати список товарів із низьким запасом.',
      );
    }
  }

  Future<List<ProductWithCategory>> getLowStockProductsWithCategory(
    int threshold,
  ) async {
    try {
      final db = await _dbHelper.database;
      final maps = await db.rawQuery('''
        SELECT p.*, c.${DbConstants.colCategoryName} AS ${DbConstants.aliasCategoryName}
        FROM ${DbConstants.tableProducts} p
        INNER JOIN ${DbConstants.tableCategories} c
          ON p.${DbConstants.colProductCategoryId} = c.${DbConstants.colCategoryId}
        WHERE p.${DbConstants.colProductStock} < ?
        ORDER BY p.${DbConstants.colProductStock} ASC, p.${DbConstants.colProductName} ASC
      ''', [threshold]);
      return maps.map(ProductWithCategory.fromMap).toList();
    } catch (e) {
      debugPrint('getLowStockProductsWithCategory error: $e');
      throw const CatalogException(
        'Не вдалося отримати товари з низьким запасом.',
      );
    }
  }

  Future<int> updatePricesInCategory(int categoryId, double multiplier) async {
    if (multiplier <= 0) {
      throw const CatalogException('Коефіцієнт ціни має бути більшим за 0.');
    }
    try {
      final db = await _dbHelper.database;
      return await db.rawUpdate('''
        UPDATE ${DbConstants.tableProducts}
        SET ${DbConstants.colProductPrice} = ROUND(${DbConstants.colProductPrice} * ?, 2)
        WHERE ${DbConstants.colProductCategoryId} = ?
      ''', [multiplier, categoryId]);
    } catch (e) {
      debugPrint('updatePricesInCategory error: $e');
      throw const CatalogException(
        'Не вдалося оновити ціни в обраній категорії.',
      );
    }
  }

  Future<void> seedDemoData() async {
    try {
      final db = await _dbHelper.database;
      final now = DateTime.now();

      await db.transaction((txn) async {
        final electronicsId = await txn.insert(
          DbConstants.tableCategories,
          const Category(
            name: 'Електроніка',
            description: 'Смартфони, ноутбуки та сучасні аксесуари',
          ).toMap(),
          conflictAlgorithm: ConflictAlgorithm.ignore,
        );

        final appliancesId = await txn.insert(
          DbConstants.tableCategories,
          const Category(
            name: 'Побутова техніка',
            description: 'Техніка для кухні та дому',
          ).toMap(),
          conflictAlgorithm: ConflictAlgorithm.ignore,
        );

        final groceriesId = await txn.insert(
          DbConstants.tableCategories,
          const Category(
            name: 'Продукти харчування',
            description: 'Кава, чай та корисні перекуси',
          ).toMap(),
          conflictAlgorithm: ConflictAlgorithm.ignore,
        );

        final demoProducts = <Product>[
          if (electronicsId > 0) ...[
            Product(
              name: 'Ноутбук ProBook 15',
              price: 32500.00,
              categoryId: electronicsId,
              stock: 3,
              createdAt: now.subtract(const Duration(days: 5)),
            ),
            Product(
              name: 'Бездротові навушники AirSound',
              price: 4200.00,
              categoryId: electronicsId,
              stock: 14,
              createdAt: now.subtract(const Duration(days: 3)),
            ),
            Product(
              name: 'Механічна клавіатура KeyPro',
              price: 2850.00,
              categoryId: electronicsId,
              stock: 2,
              createdAt: now.subtract(const Duration(days: 1)),
            ),
          ],
          if (appliancesId > 0) ...[
            Product(
              name: 'Кавоварка Espresso Barista',
              price: 15900.00,
              categoryId: appliancesId,
              stock: 4,
              createdAt: now.subtract(const Duration(days: 4)),
            ),
            Product(
              name: 'Електрочайник GlassBoil',
              price: 1450.00,
              categoryId: appliancesId,
              stock: 18,
              createdAt: now.subtract(const Duration(days: 2)),
            ),
          ],
          if (groceriesId > 0) ...[
            Product(
              name: 'Кава зернова Arabica 1 кг',
              price: 780.00,
              categoryId: groceriesId,
              stock: 25,
              createdAt: now.subtract(const Duration(days: 2)),
            ),
            Product(
              name: 'Зелений чай Matcha Premium',
              price: 490.00,
              categoryId: groceriesId,
              stock: 1,
              createdAt: now,
            ),
          ],
        ];

        for (final product in demoProducts) {
          await txn.insert(DbConstants.tableProducts, product.toMap());
        }
      });
    } catch (e) {
      debugPrint('seedDemoData error: $e');
      throw const CatalogException('Не вдалося заповнити демо-дані.');
    }
  }
}