import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../constants/db_constants.dart';
import 'db_factory_init.dart' as db_init;

class CatalogDatabase {
  static final CatalogDatabase instance = CatalogDatabase._init();

  Database? _database;
  final String? _customPath;

  CatalogDatabase._init() : _customPath = null;

  CatalogDatabase.forTesting(String dbPath) : _customPath = dbPath;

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
      debugPrint('CatalogDatabase._initDB error: $e');
      rethrow;
    }
  }

  Future<void> _onConfigure(Database db) async {
    await db.execute(DbConstants.pragmaForeignKeysOn);
  }

  Future<void> _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE ${DbConstants.tableCategories} (
        ${DbConstants.colCategoryId} INTEGER PRIMARY KEY AUTOINCREMENT,
        ${DbConstants.colCategoryName} TEXT NOT NULL UNIQUE,
        ${DbConstants.colCategoryDescription} TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE ${DbConstants.tableProducts} (
        ${DbConstants.colProductId} INTEGER PRIMARY KEY AUTOINCREMENT,
        ${DbConstants.colProductName} TEXT NOT NULL,
        ${DbConstants.colProductPrice} REAL NOT NULL,
        ${DbConstants.colProductCategoryId} INTEGER NOT NULL,
        ${DbConstants.colProductStock} INTEGER NOT NULL,
        ${DbConstants.colProductCreatedAt} TEXT NOT NULL,
        FOREIGN KEY (${DbConstants.colProductCategoryId})
          REFERENCES ${DbConstants.tableCategories} (${DbConstants.colCategoryId})
          ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE INDEX ${DbConstants.idxProductCategoryId}
      ON ${DbConstants.tableProducts} (${DbConstants.colProductCategoryId})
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
