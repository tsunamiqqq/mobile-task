import 'package:flutter_test/flutter_test.dart';
import 'package:order_system/constants/app_constants.dart';
import 'package:order_system/constants/db_constants.dart';
import 'package:order_system/database/orders_database.dart';
import 'package:order_system/models/order_item.dart';
import 'package:order_system/models/product.dart';
import 'package:order_system/repositories/order_service.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  late OrdersDatabase testDb;
  late OrderService service;

  setUp(() {
    testDb = OrdersDatabase.forTesting(inMemoryDatabasePath);
    service = OrderService(db: testDb);
  });

  tearDown(() async {
    await testDb.close();
  });

  test('БД вмикає foreign_keys та створює три індекси', () async {
    final db = await testDb.database;

    final fkResult = await db.rawQuery('PRAGMA foreign_keys');
    expect(fkResult.first.values.first, 1);

    final indexes = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type = 'index'",
    );
    final indexNames = indexes.map((r) => r['name']).toSet();
    expect(indexNames, contains(DbConstants.idxOrderUser));
    expect(indexNames, contains(DbConstants.idxItemOrder));
    expect(indexNames, contains(DbConstants.idxItemProduct));
  });

  test('Транзакція createOrder створює замовлення та зменшує stock', () async {
    final laptopId = await service.insertProduct(
      const Product(name: 'Ноутбук', price: 30000, stock: 5),
    );
    final mouseId = await service.insertProduct(
      const Product(name: 'Миша', price: 1000, stock: 10),
    );

    final orderId = await service.createOrder(1, [
      OrderItemRequest(productId: laptopId, quantity: 2),
      OrderItemRequest(productId: mouseId, quantity: 3),
    ]);

    expect(orderId, greaterThan(0));

    final details = await service.getOrderDetailsTyped(orderId);
    expect(details, isNotNull);
    expect(details!.order.totalAmount, 63000.0);
    expect(details.order.status, AppConstants.statusPending);
    expect(details.items.length, 2);

    final products = await service.getAllProducts();
    final laptop = products.firstWhere((p) => p.id == laptopId);
    final mouse = products.firstWhere((p) => p.id == mouseId);
    expect(laptop.stock, 3);
    expect(mouse.stock, 7);
  });

  test('Rollback при нестачі товару не змінює stock жодного товару', () async {
    final p1 = await service.insertProduct(
      const Product(name: 'Клавіатура', price: 2500, stock: 5),
    );
    final p2 = await service.insertProduct(
      const Product(name: 'Монітор', price: 12000, stock: 1),
    );

    await expectLater(
      service.createOrder(1, [
        OrderItemRequest(productId: p1, quantity: 2),
        OrderItemRequest(productId: p2, quantity: 4),
      ]),
      throwsA(isA<OrderException>()),
    );

    expect(await service.getAllOrders(), isEmpty);
    final products = await service.getAllProducts();
    expect(products.firstWhere((p) => p.id == p1).stock, 5);
    expect(products.firstWhere((p) => p.id == p2).stock, 1);
  });

  test('cancelOrder повертає товари на склад та оновлює статус', () async {
    final p1 = await service.insertProduct(
      const Product(name: 'Навушники', price: 4000, stock: 10),
    );

    final orderId = await service.createOrder(2, [
      OrderItemRequest(productId: p1, quantity: 4),
    ]);

    expect((await service.getAllProducts()).first.stock, 6);

    final cancelled = await service.cancelOrder(orderId);
    expect(cancelled, isTrue);

    final details = await service.getOrderDetailsTyped(orderId);
    expect(details!.order.status, AppConstants.statusCancelled);
    expect((await service.getAllProducts()).first.stock, 10);

    await expectLater(
      service.cancelOrder(orderId),
      throwsA(isA<OrderException>()),
    );
  });

  test('Batch операції, видалення старих замовлень та звіти', () async {
    await service.batchInsertProducts(const [
      Product(name: 'Товар А', price: 500, stock: 20),
      Product(name: 'Товар Б', price: 1500, stock: 15),
    ]);

    final products = await service.getAllProducts();
    final aId = products.firstWhere((p) => p.name == 'Товар А').id!;
    final bId = products.firstWhere((p) => p.name == 'Товар Б').id!;

    final oldOrderId = await service.createOrder(
      1,
      [OrderItemRequest(productId: aId, quantity: 5)],
      createdAt: DateTime.now().subtract(const Duration(days: 40)),
    );
    final freshOrderId = await service.createOrder(
      2,
      [
        OrderItemRequest(productId: aId, quantity: 2),
        OrderItemRequest(productId: bId, quantity: 3),
      ],
    );

    await service.updateOrdersStatus(
      [oldOrderId, freshOrderId],
      AppConstants.statusCompleted,
    );

    final stats = await service.getSalesStatsTyped();
    expect(stats.totalOrders, 2);
    expect(stats.completedOrders, 2);
    expect(stats.revenue, 8000.0);

    final top = await service.getTopProductsTyped(5);
    expect(top.first.product.name, 'Товар А');
    expect(top.first.totalSold, 7);

    final deletedCount = await service.deleteOldOrders(
      DateTime.now().subtract(const Duration(days: 30)),
    );
    expect(deletedCount, 1);

    final remainingOrders = await service.getAllOrders();
    expect(remainingOrders.length, 1);
    expect(remainingOrders.first.order.id, freshOrderId);

    final db = await testDb.database;
    final orphanItems = await db.query(
      DbConstants.tableOrderItems,
      where: '${DbConstants.colItemOrderId} = ?',
      whereArgs: [oldOrderId],
    );
    expect(orphanItems, isEmpty);
  });
}
