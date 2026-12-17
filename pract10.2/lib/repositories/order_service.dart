import 'package:flutter/foundation.dart' show debugPrint;
import 'package:sqflite/sqflite.dart';

import '../constants/app_constants.dart';
import '../constants/db_constants.dart';
import '../database/orders_database.dart';
import '../models/order.dart';
import '../models/order_item.dart';
import '../models/product.dart';

class OrderException implements Exception {
  final String message;

  const OrderException(this.message);

  @override
  String toString() => message;
}

class OrderService {
  final OrdersDatabase _db;

  OrderService({OrdersDatabase? db}) : _db = db ?? OrdersDatabase.instance;

  Future<int> insertProduct(Product product) async {
    try {
      final db = await _db.database;
      return await db.insert(DbConstants.tableProducts, product.toMap());
    } catch (e) {
      debugPrint('insertProduct error: $e');
      throw const OrderException('Не вдалося додати товар.');
    }
  }

  Future<void> batchInsertProducts(List<Product> products) async {
    if (products.isEmpty) return;
    try {
      final db = await _db.database;
      final batch = db.batch();
      for (final product in products) {
        batch.insert(DbConstants.tableProducts, product.toMap());
      }
      await batch.commit(noResult: true);
    } catch (e) {
      debugPrint('batchInsertProducts error: $e');
      throw const OrderException('Не вдалося додати список товарів.');
    }
  }

  Future<List<Product>> getAllProducts() async {
    try {
      final db = await _db.database;
      final maps = await db.query(
        DbConstants.tableProducts,
        orderBy: '${DbConstants.colProductName} ASC',
      );
      return maps.map(Product.fromMap).toList();
    } catch (e) {
      debugPrint('getAllProducts error: $e');
      throw const OrderException('Не вдалося завантажити товари.');
    }
  }

  Future<int> updateProduct(Product product) async {
    if (product.id == null) {
      throw const OrderException('Неможливо оновити товар без ID.');
    }
    try {
      final db = await _db.database;
      return await db.update(
        DbConstants.tableProducts,
        product.toMap(),
        where: '${DbConstants.colProductId} = ?',
        whereArgs: [product.id],
      );
    } catch (e) {
      debugPrint('updateProduct error: $e');
      throw const OrderException('Не вдалося оновити товар.');
    }
  }

  Future<int> deleteProduct(int id) async {
    try {
      final db = await _db.database;
      return await db.delete(
        DbConstants.tableProducts,
        where: '${DbConstants.colProductId} = ?',
        whereArgs: [id],
      );
    } on DatabaseException catch (e) {
      if (e.getResultCode() == 787 ||
          e.toString().contains('FOREIGN KEY constraint failed')) {
        throw const OrderException(
          'Неможливо видалити товар, оскільки він є в існуючих замовленнях.',
        );
      }
      debugPrint('deleteProduct error: $e');
      throw const OrderException('Не вдалося видалити товар.');
    } catch (e) {
      debugPrint('deleteProduct unexpected error: $e');
      throw const OrderException('Не вдалося видалити товар.');
    }
  }

  Future<int> createOrder(
    int userId,
    List<OrderItemRequest> items, {
    DateTime? createdAt,
    String status = AppConstants.statusPending,
  }) async {
    if (items.isEmpty) {
      throw const OrderException('Додайте хоча б один товар до замовлення.');
    }

    final db = await _db.database;

    try {
      return await db.transaction((txn) async {
        final mergedQuantities = <int, int>{};
        for (final item in items) {
          if (item.quantity <= 0) {
            throw const OrderException('Кількість товару має бути більшою за 0.');
          }
          mergedQuantities[item.productId] =
              (mergedQuantities[item.productId] ?? 0) + item.quantity;
        }

        final productPrices = <int, double>{};
        double totalAmount = 0.0;

        for (final entry in mergedQuantities.entries) {
          final productId = entry.key;
          final requestedQty = entry.value;

          final rows = await txn.query(
            DbConstants.tableProducts,
            where: '${DbConstants.colProductId} = ?',
            whereArgs: [productId],
          );

          if (rows.isEmpty) {
            throw OrderException('Товар #$productId не знайдено.');
          }

          final product = Product.fromMap(rows.first);
          if (product.stock < requestedQty) {
            throw OrderException(
              'Недостатньо товару "${product.name}" на складі (доступно: ${product.stock}, потрібно: $requestedQty). Транзакцію скасовано.',
            );
          }

          productPrices[productId] = product.price;
          totalAmount += product.price * requestedQty;
        }

        final orderId = await txn.insert(
          DbConstants.tableOrders,
          Order(
            userId: userId,
            totalAmount: double.parse(totalAmount.toStringAsFixed(2)),
            status: status,
            createdAt: createdAt ?? DateTime.now(),
          ).toMap(),
        );

        final batch = txn.batch();
        for (final entry in mergedQuantities.entries) {
          final productId = entry.key;
          final quantity = entry.value;
          final price = productPrices[productId]!;

          batch.insert(
            DbConstants.tableOrderItems,
            OrderItem(
              orderId: orderId,
              productId: productId,
              quantity: quantity,
              price: price,
            ).toMap(),
          );

          batch.rawUpdate(
            'UPDATE ${DbConstants.tableProducts} '
            'SET ${DbConstants.colProductStock} = ${DbConstants.colProductStock} - ? '
            'WHERE ${DbConstants.colProductId} = ?',
            [quantity, productId],
          );
        }

        await batch.commit(noResult: true);
        return orderId;
      });
    } on OrderException {
      rethrow;
    } catch (e) {
      debugPrint('createOrder error: $e');
      throw const OrderException('Не вдалося створити замовлення.');
    }
  }

  Future<bool> cancelOrder(int orderId) async {
    final db = await _db.database;

    try {
      return await db.transaction((txn) async {
        final orderRows = await txn.query(
          DbConstants.tableOrders,
          where: '${DbConstants.colOrderId} = ?',
          whereArgs: [orderId],
        );

        if (orderRows.isEmpty) {
          throw OrderException('Замовлення #$orderId не знайдено.');
        }

        final currentStatus =
            orderRows.first[DbConstants.colOrderStatus] as String;
        if (currentStatus == AppConstants.statusCancelled) {
          throw OrderException('Замовлення #$orderId вже скасоване.');
        }

        final items = await txn.query(
          DbConstants.tableOrderItems,
          where: '${DbConstants.colItemOrderId} = ?',
          whereArgs: [orderId],
        );

        final batch = txn.batch();
        for (final item in items) {
          batch.rawUpdate(
            'UPDATE ${DbConstants.tableProducts} '
            'SET ${DbConstants.colProductStock} = ${DbConstants.colProductStock} + ? '
            'WHERE ${DbConstants.colProductId} = ?',
            [
              item[DbConstants.colItemQuantity],
              item[DbConstants.colItemProductId],
            ],
          );
        }

        batch.update(
          DbConstants.tableOrders,
          {DbConstants.colOrderStatus: AppConstants.statusCancelled},
          where: '${DbConstants.colOrderId} = ?',
          whereArgs: [orderId],
        );

        await batch.commit(noResult: true);
        return true;
      });
    } on OrderException {
      rethrow;
    } catch (e) {
      debugPrint('cancelOrder error: $e');
      throw const OrderException('Не вдалося скасувати замовлення.');
    }
  }

  Future<void> updateOrdersStatus(List<int> orderIds, String status) async {
    if (orderIds.isEmpty) return;
    try {
      final db = await _db.database;
      final batch = db.batch();
      for (final orderId in orderIds) {
        batch.update(
          DbConstants.tableOrders,
          {DbConstants.colOrderStatus: status},
          where: '${DbConstants.colOrderId} = ?',
          whereArgs: [orderId],
        );
      }
      await batch.commit(noResult: true);
    } catch (e) {
      debugPrint('updateOrdersStatus error: $e');
      throw const OrderException('Не вдалося оновити статус замовлень.');
    }
  }

  Future<int> deleteOldOrders(DateTime before) async {
    try {
      final db = await _db.database;
      final rows = await db.query(
        DbConstants.tableOrders,
        columns: [DbConstants.colOrderId],
        where:
            '${DbConstants.colOrderCreatedAt} < ? AND ${DbConstants.colOrderStatus} = ?',
        whereArgs: [before.toIso8601String(), AppConstants.statusCompleted],
      );

      if (rows.isEmpty) return 0;

      final batch = db.batch();
      for (final row in rows) {
        batch.delete(
          DbConstants.tableOrders,
          where: '${DbConstants.colOrderId} = ?',
          whereArgs: [row[DbConstants.colOrderId]],
        );
      }
      await batch.commit(noResult: true);
      return rows.length;
    } catch (e) {
      debugPrint('deleteOldOrders error: $e');
      throw const OrderException('Не вдалося видалити старі замовлення.');
    }
  }

  Future<List<OrderSummary>> getAllOrders({String? statusFilter}) async {
    try {
      final db = await _db.database;
      final whereSql = statusFilter != null
          ? 'WHERE o.${DbConstants.colOrderStatus} = ?'
          : '';
      final whereArgs = statusFilter != null ? [statusFilter] : <Object>[];

      final rows = await db.rawQuery('''
        SELECT o.*, COUNT(oi.${DbConstants.colItemId}) AS ${DbConstants.aliasItemsCount}
        FROM ${DbConstants.tableOrders} o
        LEFT JOIN ${DbConstants.tableOrderItems} oi
          ON o.${DbConstants.colOrderId} = oi.${DbConstants.colItemOrderId}
        $whereSql
        GROUP BY o.${DbConstants.colOrderId}
        ORDER BY o.${DbConstants.colOrderCreatedAt} DESC
      ''', whereArgs);

      return rows.map(OrderSummary.fromMap).toList();
    } catch (e) {
      debugPrint('getAllOrders error: $e');
      throw const OrderException('Не вдалося завантажити замовлення.');
    }
  }

  Future<Map<String, dynamic>?> getOrderDetails(int orderId) async {
    try {
      final db = await _db.database;
      final orderData = await db.rawQuery('''
        SELECT o.*, COUNT(oi.${DbConstants.colItemId}) AS ${DbConstants.aliasItemsCount}
        FROM ${DbConstants.tableOrders} o
        LEFT JOIN ${DbConstants.tableOrderItems} oi
          ON o.${DbConstants.colOrderId} = oi.${DbConstants.colItemOrderId}
        WHERE o.${DbConstants.colOrderId} = ?
        GROUP BY o.${DbConstants.colOrderId}
      ''', [orderId]);

      if (orderData.isEmpty) return null;

      final items = await db.rawQuery('''
        SELECT oi.*, p.${DbConstants.colProductName} AS ${DbConstants.aliasProductName}
        FROM ${DbConstants.tableOrderItems} oi
        INNER JOIN ${DbConstants.tableProducts} p
          ON oi.${DbConstants.colItemProductId} = p.${DbConstants.colProductId}
        WHERE oi.${DbConstants.colItemOrderId} = ?
        ORDER BY p.${DbConstants.colProductName} ASC
      ''', [orderId]);

      return {
        'order': orderData.first,
        'items': items,
      };
    } catch (e) {
      debugPrint('getOrderDetails error: $e');
      throw const OrderException('Не вдалося завантажити деталі замовлення.');
    }
  }

  Future<OrderDetails?> getOrderDetailsTyped(int orderId) async {
    final data = await getOrderDetails(orderId);
    if (data == null) return null;

    final orderMap = data['order'] as Map<String, dynamic>;
    final itemMaps = data['items'] as List<Map<String, dynamic>>;

    return OrderDetails(
      order: Order.fromMap(orderMap),
      itemsCount: (orderMap[DbConstants.aliasItemsCount] as num?)?.toInt() ?? 0,
      items: itemMaps.map(OrderItemDetail.fromMap).toList(),
    );
  }

  Future<List<Map<String, dynamic>>> getTopProducts(int limit) async {
    try {
      final db = await _db.database;
      return await db.rawQuery('''
        SELECT p.*, SUM(oi.${DbConstants.colItemQuantity}) AS ${DbConstants.aliasTotalSold}
        FROM ${DbConstants.tableProducts} p
        INNER JOIN ${DbConstants.tableOrderItems} oi
          ON p.${DbConstants.colProductId} = oi.${DbConstants.colItemProductId}
        INNER JOIN ${DbConstants.tableOrders} o
          ON oi.${DbConstants.colItemOrderId} = o.${DbConstants.colOrderId}
        WHERE o.${DbConstants.colOrderStatus} = ?
        GROUP BY p.${DbConstants.colProductId}
        ORDER BY ${DbConstants.aliasTotalSold} DESC
        LIMIT ?
      ''', [AppConstants.statusCompleted, limit]);
    } catch (e) {
      debugPrint('getTopProducts error: $e');
      throw const OrderException('Не вдалося отримати популярні товари.');
    }
  }

  Future<List<TopProduct>> getTopProductsTyped(int limit) async {
    final rows = await getTopProducts(limit);
    return rows.map(TopProduct.fromMap).toList();
  }

  Future<Map<String, dynamic>> getSalesStats() async {
    try {
      final db = await _db.database;

      final totalRevenue = await db.rawQuery('''
        SELECT SUM(${DbConstants.colOrderTotalAmount}) AS ${DbConstants.aliasRevenue}
        FROM ${DbConstants.tableOrders}
        WHERE ${DbConstants.colOrderStatus} = ?
      ''', [AppConstants.statusCompleted]);

      final ordersCount = await db.rawQuery('''
        SELECT
          COUNT(*) AS ${DbConstants.aliasTotal},
          SUM(CASE WHEN ${DbConstants.colOrderStatus} = '${AppConstants.statusPending}' THEN 1 ELSE 0 END) AS ${DbConstants.aliasPending},
          SUM(CASE WHEN ${DbConstants.colOrderStatus} = '${AppConstants.statusCompleted}' THEN 1 ELSE 0 END) AS ${DbConstants.aliasCompleted},
          SUM(CASE WHEN ${DbConstants.colOrderStatus} = '${AppConstants.statusCancelled}' THEN 1 ELSE 0 END) AS ${DbConstants.aliasCancelled}
        FROM ${DbConstants.tableOrders}
      ''');

      return {
        'revenue':
            (totalRevenue.first[DbConstants.aliasRevenue] as num?)?.toDouble() ??
                0.0,
        'orders': ordersCount.first,
      };
    } catch (e) {
      debugPrint('getSalesStats error: $e');
      throw const OrderException('Не вдалося завантажити статистику продажів.');
    }
  }

  Future<SalesStats> getSalesStatsTyped() async {
    final data = await getSalesStats();
    final orders = data['orders'] as Map<String, dynamic>;

    return SalesStats(
      revenue: (data['revenue'] as num?)?.toDouble() ?? 0.0,
      totalOrders: (orders[DbConstants.aliasTotal] as num?)?.toInt() ?? 0,
      pendingOrders: (orders[DbConstants.aliasPending] as num?)?.toInt() ?? 0,
      completedOrders:
          (orders[DbConstants.aliasCompleted] as num?)?.toInt() ?? 0,
      cancelledOrders:
          (orders[DbConstants.aliasCancelled] as num?)?.toInt() ?? 0,
    );
  }

  Future<void> seedDemoData() async {
    try {
      final existingProducts = await getAllProducts();
      if (existingProducts.isNotEmpty) return;

      final demoProducts = const [
        Product(name: 'Ноутбук ProBook 15', price: 32500.00, stock: 8),
        Product(name: 'Бездротові навушники AirSound', price: 4200.00, stock: 15),
        Product(name: 'Механічна клавіатура KeyPro', price: 2850.00, stock: 12),
        Product(name: 'Ігрова миша SwiftClick', price: 1650.00, stock: 20),
        Product(name: 'Монітор UltraView 27"', price: 11400.00, stock: 6),
        Product(name: 'USB-C Хаб 7-в-1', price: 1250.00, stock: 25),
      ];

      await batchInsertProducts(demoProducts);
      final inserted = await getAllProducts();
      final byName = {for (final p in inserted) p.name: p.id!};
      final now = DateTime.now();

      await createOrder(
        1,
        [
          OrderItemRequest(productId: byName['Ноутбук ProBook 15']!, quantity: 1),
          OrderItemRequest(
            productId: byName['Ігрова миша SwiftClick']!,
            quantity: 2,
          ),
        ],
        createdAt: now.subtract(const Duration(days: 45)),
        status: AppConstants.statusCompleted,
      );

      await createOrder(
        2,
        [
          OrderItemRequest(
            productId: byName['Бездротові навушники AirSound']!,
            quantity: 3,
          ),
          OrderItemRequest(
            productId: byName['USB-C Хаб 7-в-1']!,
            quantity: 2,
          ),
        ],
        createdAt: now.subtract(const Duration(days: 10)),
        status: AppConstants.statusCompleted,
      );

      await createOrder(
        3,
        [
          OrderItemRequest(
            productId: byName['Механічна клавіатура KeyPro']!,
            quantity: 2,
          ),
          OrderItemRequest(
            productId: byName['Ігрова миша SwiftClick']!,
            quantity: 1,
          ),
        ],
        createdAt: now.subtract(const Duration(hours: 6)),
        status: AppConstants.statusPending,
      );

      await createOrder(
        1,
        [
          OrderItemRequest(
            productId: byName['Монітор UltraView 27"']!,
            quantity: 1,
          ),
          OrderItemRequest(
            productId: byName['USB-C Хаб 7-в-1']!,
            quantity: 3,
          ),
        ],
        createdAt: now.subtract(const Duration(hours: 2)),
        status: AppConstants.statusPending,
      );
    } catch (e) {
      debugPrint('seedDemoData error: $e');
      throw const OrderException('Не вдалося заповнити демо-дані.');
    }
  }
}
