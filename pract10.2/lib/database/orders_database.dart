import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../constants/db_constants.dart';
import 'db_factory_init.dart' as db_init;

class OrdersDatabase {
  static final OrdersDatabase instance = OrdersDatabase._init();

  Database? _database;
  final String? _customPath;

  OrdersDatabase._init() : _customPath = null;

  OrdersDatabase.forTesting(String dbPath) : _customPath = dbPath;

  static void initializePlatformDatabaseFactory() {
    db_init.initializePlatformDatabaseFactory();
  }

  Future<Database> get database async {
    if (_database != null && _database!.isOpen) {
      return _database!;
    }
    _database = await _initDB(_customPath ?? DbConstants.databaseName);
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    try {
      final String path;
      if (kIsWeb || filePath == inMemoryDatabasePath || p.isAbsolute(filePath)) {
        path = filePath;
      } else {
        final dbPath = await getDatabasesPath();
        path = p.join(dbPath, filePath);
      }

      return await openDatabase(
        path,
        version: DbConstants.databaseVersion,
        singleInstance: filePath != inMemoryDatabasePath,
        onConfigure: _onConfigure,
        onCreate: _createDB,
      );
    } catch (e) {
      debugPrint('OrdersDatabase._initDB error: $e');
      rethrow;
    }
  }

  Future<void> _onConfigure(Database db) async {
    await db.execute(DbConstants.pragmaForeignKeysOn);
  }

  Future<void> _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE ${DbConstants.tableProducts} (
        ${DbConstants.colProductId} INTEGER PRIMARY KEY AUTOINCREMENT,
        ${DbConstants.colProductName} TEXT NOT NULL,
        ${DbConstants.colProductPrice} REAL NOT NULL,
        ${DbConstants.colProductStock} INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE ${DbConstants.tableOrders} (
        ${DbConstants.colOrderId} INTEGER PRIMARY KEY AUTOINCREMENT,
        ${DbConstants.colOrderUserId} INTEGER NOT NULL,
        ${DbConstants.colOrderTotalAmount} REAL NOT NULL,
        ${DbConstants.colOrderStatus} TEXT NOT NULL,
        ${DbConstants.colOrderCreatedAt} TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE ${DbConstants.tableOrderItems} (
        ${DbConstants.colItemId} INTEGER PRIMARY KEY AUTOINCREMENT,
        ${DbConstants.colItemOrderId} INTEGER NOT NULL,
        ${DbConstants.colItemProductId} INTEGER NOT NULL,
        ${DbConstants.colItemQuantity} INTEGER NOT NULL,
        ${DbConstants.colItemPrice} REAL NOT NULL,
        FOREIGN KEY (${DbConstants.colItemOrderId})
          REFERENCES ${DbConstants.tableOrders} (${DbConstants.colOrderId})
          ON DELETE CASCADE,
        FOREIGN KEY (${DbConstants.colItemProductId})
          REFERENCES ${DbConstants.tableProducts} (${DbConstants.colProductId})
      )
    ''');

    await db.execute('''
      CREATE INDEX ${DbConstants.idxOrderUser}
      ON ${DbConstants.tableOrders} (${DbConstants.colOrderUserId})
    ''');
    await db.execute('''
      CREATE INDEX ${DbConstants.idxItemOrder}
      ON ${DbConstants.tableOrderItems} (${DbConstants.colItemOrderId})
    ''');
    await db.execute('''
      CREATE INDEX ${DbConstants.idxItemProduct}
      ON ${DbConstants.tableOrderItems} (${DbConstants.colItemProductId})
    ''');
  }

  Future<void> close() async {
    final db = _database;
    if (db != null && db.isOpen) {
      await db.close();
      _database = null;
    }
  }
}
