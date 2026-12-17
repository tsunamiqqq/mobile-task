import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../constants/app_constants.dart';
import '../constants/db_constants.dart';
import 'db_factory_init.dart' as db_init;

class AuditDatabase {
  static final AuditDatabase instance = AuditDatabase._init();

  Database? _database;
  final String? _customPath;

  AuditDatabase._init() : _customPath = null;

  AuditDatabase.forTesting(String dbPath) : _customPath = dbPath;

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
      debugPrint('AuditDatabase._initDB error: $e');
      rethrow;
    }
  }

  Future<void> _onConfigure(Database db) async {
    await db.execute(DbConstants.pragmaForeignKeysOn);
  }

  Future<void> _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE ${DbConstants.tableAuditContext} (
        ${DbConstants.colContextId} INTEGER PRIMARY KEY CHECK (${DbConstants.colContextId} = 1),
        ${DbConstants.colContextActor} TEXT NOT NULL
      )
    ''');

    await db.insert(DbConstants.tableAuditContext, {
      DbConstants.colContextId: 1,
      DbConstants.colContextActor: AppConstants.defaultActor,
    });

    await db.execute('''
      CREATE TABLE ${DbConstants.tableUsers} (
        ${DbConstants.colUserId} INTEGER PRIMARY KEY AUTOINCREMENT,
        ${DbConstants.colUserName} TEXT NOT NULL,
        ${DbConstants.colUserEmail} TEXT NOT NULL UNIQUE,
        ${DbConstants.colUserRole} TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE ${DbConstants.tableTasks} (
        ${DbConstants.colTaskId} INTEGER PRIMARY KEY AUTOINCREMENT,
        ${DbConstants.colTaskTitle} TEXT NOT NULL,
        ${DbConstants.colTaskStatus} TEXT NOT NULL,
        ${DbConstants.colTaskPriority} TEXT NOT NULL,
        ${DbConstants.colTaskAssigneeId} INTEGER,
        FOREIGN KEY (${DbConstants.colTaskAssigneeId})
          REFERENCES ${DbConstants.tableUsers} (${DbConstants.colUserId})
          ON DELETE SET NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE ${DbConstants.tableAuditLogs} (
        ${DbConstants.colAuditId} INTEGER PRIMARY KEY AUTOINCREMENT,
        ${DbConstants.colAuditTableName} TEXT NOT NULL,
        ${DbConstants.colAuditRecordId} INTEGER NOT NULL,
        ${DbConstants.colAuditAction} TEXT NOT NULL,
        ${DbConstants.colAuditOldValues} TEXT,
        ${DbConstants.colAuditNewValues} TEXT,
        ${DbConstants.colAuditChangedBy} TEXT NOT NULL,
        ${DbConstants.colAuditChangedAt} TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE INDEX ${DbConstants.idxTasksAssignee}
      ON ${DbConstants.tableTasks} (${DbConstants.colTaskAssigneeId})
    ''');
    await db.execute('''
      CREATE INDEX ${DbConstants.idxAuditTable}
      ON ${DbConstants.tableAuditLogs} (${DbConstants.colAuditTableName})
    ''');
    await db.execute('''
      CREATE INDEX ${DbConstants.idxAuditAction}
      ON ${DbConstants.tableAuditLogs} (${DbConstants.colAuditAction})
    ''');
    await db.execute('''
      CREATE INDEX ${DbConstants.idxAuditChangedAt}
      ON ${DbConstants.tableAuditLogs} (${DbConstants.colAuditChangedAt} DESC)
    ''');
    await db.execute('''
      CREATE INDEX ${DbConstants.idxAuditRecord}
      ON ${DbConstants.tableAuditLogs} (${DbConstants.colAuditTableName}, ${DbConstants.colAuditRecordId})
    ''');

    await _createTriggers(db);
  }

  Future<void> _createTriggers(Database db) async {
    const actorSubquery =
        "COALESCE((SELECT ${DbConstants.colContextActor} FROM ${DbConstants.tableAuditContext} WHERE ${DbConstants.colContextId} = 1), '${AppConstants.defaultActor}')";
    const nowExpr = "strftime('%Y-%m-%dT%H:%M:%fZ', 'now')";

    await db.execute('''
      CREATE TRIGGER ${DbConstants.trgUsersInsert}
      AFTER INSERT ON ${DbConstants.tableUsers}
      BEGIN
        INSERT INTO ${DbConstants.tableAuditLogs} (
          ${DbConstants.colAuditTableName},
          ${DbConstants.colAuditRecordId},
          ${DbConstants.colAuditAction},
          ${DbConstants.colAuditOldValues},
          ${DbConstants.colAuditNewValues},
          ${DbConstants.colAuditChangedBy},
          ${DbConstants.colAuditChangedAt}
        ) VALUES (
          '${DbConstants.tableUsers}',
          NEW.${DbConstants.colUserId},
          '${AppConstants.actionInsert}',
          NULL,
          json_object(
            'id', NEW.${DbConstants.colUserId},
            'name', NEW.${DbConstants.colUserName},
            'email', NEW.${DbConstants.colUserEmail},
            'role', NEW.${DbConstants.colUserRole}
          ),
          $actorSubquery,
          $nowExpr
        );
      END
    ''');

    await db.execute('''
      CREATE TRIGGER ${DbConstants.trgUsersUpdate}
      AFTER UPDATE ON ${DbConstants.tableUsers}
      WHEN OLD.${DbConstants.colUserName} IS NOT NEW.${DbConstants.colUserName}
        OR OLD.${DbConstants.colUserEmail} IS NOT NEW.${DbConstants.colUserEmail}
        OR OLD.${DbConstants.colUserRole} IS NOT NEW.${DbConstants.colUserRole}
      BEGIN
        INSERT INTO ${DbConstants.tableAuditLogs} (
          ${DbConstants.colAuditTableName},
          ${DbConstants.colAuditRecordId},
          ${DbConstants.colAuditAction},
          ${DbConstants.colAuditOldValues},
          ${DbConstants.colAuditNewValues},
          ${DbConstants.colAuditChangedBy},
          ${DbConstants.colAuditChangedAt}
        ) VALUES (
          '${DbConstants.tableUsers}',
          NEW.${DbConstants.colUserId},
          '${AppConstants.actionUpdate}',
          json_object(
            'id', OLD.${DbConstants.colUserId},
            'name', OLD.${DbConstants.colUserName},
            'email', OLD.${DbConstants.colUserEmail},
            'role', OLD.${DbConstants.colUserRole}
          ),
          json_object(
            'id', NEW.${DbConstants.colUserId},
            'name', NEW.${DbConstants.colUserName},
            'email', NEW.${DbConstants.colUserEmail},
            'role', NEW.${DbConstants.colUserRole}
          ),
          $actorSubquery,
          $nowExpr
        );
      END
    ''');

    await db.execute('''
      CREATE TRIGGER ${DbConstants.trgUsersDelete}
      AFTER DELETE ON ${DbConstants.tableUsers}
      BEGIN
        INSERT INTO ${DbConstants.tableAuditLogs} (
          ${DbConstants.colAuditTableName},
          ${DbConstants.colAuditRecordId},
          ${DbConstants.colAuditAction},
          ${DbConstants.colAuditOldValues},
          ${DbConstants.colAuditNewValues},
          ${DbConstants.colAuditChangedBy},
          ${DbConstants.colAuditChangedAt}
        ) VALUES (
          '${DbConstants.tableUsers}',
          OLD.${DbConstants.colUserId},
          '${AppConstants.actionDelete}',
          json_object(
            'id', OLD.${DbConstants.colUserId},
            'name', OLD.${DbConstants.colUserName},
            'email', OLD.${DbConstants.colUserEmail},
            'role', OLD.${DbConstants.colUserRole}
          ),
          NULL,
          $actorSubquery,
          $nowExpr
        );
      END
    ''');

    await db.execute('''
      CREATE TRIGGER ${DbConstants.trgTasksInsert}
      AFTER INSERT ON ${DbConstants.tableTasks}
      BEGIN
        INSERT INTO ${DbConstants.tableAuditLogs} (
          ${DbConstants.colAuditTableName},
          ${DbConstants.colAuditRecordId},
          ${DbConstants.colAuditAction},
          ${DbConstants.colAuditOldValues},
          ${DbConstants.colAuditNewValues},
          ${DbConstants.colAuditChangedBy},
          ${DbConstants.colAuditChangedAt}
        ) VALUES (
          '${DbConstants.tableTasks}',
          NEW.${DbConstants.colTaskId},
          '${AppConstants.actionInsert}',
          NULL,
          json_object(
            'id', NEW.${DbConstants.colTaskId},
            'title', NEW.${DbConstants.colTaskTitle},
            'status', NEW.${DbConstants.colTaskStatus},
            'priority', NEW.${DbConstants.colTaskPriority},
            'assigneeId', NEW.${DbConstants.colTaskAssigneeId}
          ),
          $actorSubquery,
          $nowExpr
        );
      END
    ''');

    await db.execute('''
      CREATE TRIGGER ${DbConstants.trgTasksUpdate}
      AFTER UPDATE ON ${DbConstants.tableTasks}
      WHEN OLD.${DbConstants.colTaskTitle} IS NOT NEW.${DbConstants.colTaskTitle}
        OR OLD.${DbConstants.colTaskStatus} IS NOT NEW.${DbConstants.colTaskStatus}
        OR OLD.${DbConstants.colTaskPriority} IS NOT NEW.${DbConstants.colTaskPriority}
        OR OLD.${DbConstants.colTaskAssigneeId} IS NOT NEW.${DbConstants.colTaskAssigneeId}
      BEGIN
        INSERT INTO ${DbConstants.tableAuditLogs} (
          ${DbConstants.colAuditTableName},
          ${DbConstants.colAuditRecordId},
          ${DbConstants.colAuditAction},
          ${DbConstants.colAuditOldValues},
          ${DbConstants.colAuditNewValues},
          ${DbConstants.colAuditChangedBy},
          ${DbConstants.colAuditChangedAt}
        ) VALUES (
          '${DbConstants.tableTasks}',
          NEW.${DbConstants.colTaskId},
          '${AppConstants.actionUpdate}',
          json_object(
            'id', OLD.${DbConstants.colTaskId},
            'title', OLD.${DbConstants.colTaskTitle},
            'status', OLD.${DbConstants.colTaskStatus},
            'priority', OLD.${DbConstants.colTaskPriority},
            'assigneeId', OLD.${DbConstants.colTaskAssigneeId}
          ),
          json_object(
            'id', NEW.${DbConstants.colTaskId},
            'title', NEW.${DbConstants.colTaskTitle},
            'status', NEW.${DbConstants.colTaskStatus},
            'priority', NEW.${DbConstants.colTaskPriority},
            'assigneeId', NEW.${DbConstants.colTaskAssigneeId}
          ),
          $actorSubquery,
          $nowExpr
        );
      END
    ''');

    await db.execute('''
      CREATE TRIGGER ${DbConstants.trgTasksDelete}
      AFTER DELETE ON ${DbConstants.tableTasks}
      BEGIN
        INSERT INTO ${DbConstants.tableAuditLogs} (
          ${DbConstants.colAuditTableName},
          ${DbConstants.colAuditRecordId},
          ${DbConstants.colAuditAction},
          ${DbConstants.colAuditOldValues},
          ${DbConstants.colAuditNewValues},
          ${DbConstants.colAuditChangedBy},
          ${DbConstants.colAuditChangedAt}
        ) VALUES (
          '${DbConstants.tableTasks}',
          OLD.${DbConstants.colTaskId},
          '${AppConstants.actionDelete}',
          json_object(
            'id', OLD.${DbConstants.colTaskId},
            'title', OLD.${DbConstants.colTaskTitle},
            'status', OLD.${DbConstants.colTaskStatus},
            'priority', OLD.${DbConstants.colTaskPriority},
            'assigneeId', OLD.${DbConstants.colTaskAssigneeId}
          ),
          NULL,
          $actorSubquery,
          $nowExpr
        );
      END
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