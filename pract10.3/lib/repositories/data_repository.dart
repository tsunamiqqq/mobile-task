import 'package:flutter/foundation.dart' show debugPrint;
import 'package:sqflite/sqflite.dart';

import '../constants/app_constants.dart';
import '../constants/db_constants.dart';
import '../database/audit_database.dart';
import '../models/app_user.dart';
import '../models/task_item.dart';
import 'audit_exception.dart';

class DataRepository {
  final AuditDatabase _db;

  DataRepository({AuditDatabase? db}) : _db = db ?? AuditDatabase.instance;

  Future<String> getCurrentActor() async {
    try {
      final db = await _db.database;
      final rows = await db.query(
        DbConstants.tableAuditContext,
        where: '${DbConstants.colContextId} = ?',
        whereArgs: [1],
      );
      if (rows.isEmpty) return AppConstants.defaultActor;
      return rows.first[DbConstants.colContextActor] as String;
    } catch (e) {
      debugPrint('getCurrentActor error: $e');
      return AppConstants.defaultActor;
    }
  }

  Future<void> setCurrentActor(String actor) async {
    try {
      final db = await _db.database;
      await db.insert(
        DbConstants.tableAuditContext,
        {
          DbConstants.colContextId: 1,
          DbConstants.colContextActor: actor,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    } catch (e) {
      debugPrint('setCurrentActor error: $e');
      throw const AuditException('Не вдалося змінити активного оператора.');
    }
  }

  Future<int> insertUser(AppUser user) async {
    try {
      final db = await _db.database;
      return await db.insert(
        DbConstants.tableUsers,
        user.toMap(),
        conflictAlgorithm: ConflictAlgorithm.abort,
      );
    } on DatabaseException catch (e) {
      if (e.isUniqueConstraintError()) {
        throw AuditException(
          'Користувач з email ${user.email} вже існує.',
        );
      }
      debugPrint('insertUser error: $e');
      throw const AuditException('Не вдалося додати користувача.');
    } catch (e) {
      debugPrint('insertUser unexpected error: $e');
      throw const AuditException('Не вдалося додати користувача.');
    }
  }

  Future<List<AppUser>> getAllUsers() async {
    try {
      final db = await _db.database;
      final maps = await db.query(
        DbConstants.tableUsers,
        orderBy: '${DbConstants.colUserName} ASC',
      );
      return maps.map(AppUser.fromMap).toList();
    } catch (e) {
      debugPrint('getAllUsers error: $e');
      throw const AuditException('Не вдалося завантажити користувачів.');
    }
  }

  Future<int> updateUser(AppUser user) async {
    if (user.id == null) {
      throw const AuditException('Неможливо оновити користувача без ID.');
    }
    try {
      final db = await _db.database;
      return await db.update(
        DbConstants.tableUsers,
        user.toMap(),
        where: '${DbConstants.colUserId} = ?',
        whereArgs: [user.id],
      );
    } on DatabaseException catch (e) {
      if (e.isUniqueConstraintError()) {
        throw AuditException(
          'Користувач з email "${user.email}" вже існує.',
        );
      }
      debugPrint('updateUser error: $e');
      throw const AuditException('Не вдалося оновити користувача.');
    } catch (e) {
      debugPrint('updateUser unexpected error: $e');
      throw const AuditException('Не вдалося оновити користувача.');
    }
  }

  Future<int> deleteUser(int id) async {
    try {
      final db = await _db.database;
      return await db.delete(
        DbConstants.tableUsers,
        where: '${DbConstants.colUserId} = ?',
        whereArgs: [id],
      );
    } catch (e) {
      debugPrint('deleteUser error: $e');
      throw const AuditException('Не вдалося видалити користувача.');
    }
  }

  Future<int> insertTask(TaskItem task) async {
    try {
      final db = await _db.database;
      return await db.insert(DbConstants.tableTasks, task.toMap());
    } catch (e) {
      debugPrint('insertTask error: $e');
      throw const AuditException('Не вдалося додати задачу.');
    }
  }

  Future<List<TaskWithAssignee>> getAllTasksWithAssignee() async {
    try {
      final db = await _db.database;
      final rows = await db.rawQuery('''
        SELECT t.*, u.${DbConstants.colUserName} AS ${DbConstants.aliasAssigneeName}
        FROM ${DbConstants.tableTasks} t
        LEFT JOIN ${DbConstants.tableUsers} u
          ON t.${DbConstants.colTaskAssigneeId} = u.${DbConstants.colUserId}
        ORDER BY t.${DbConstants.colTaskId} DESC
      ''');
      return rows.map(TaskWithAssignee.fromMap).toList();
    } catch (e) {
      debugPrint('getAllTasksWithAssignee error: $e');
      throw const AuditException('Не вдалося завантажити задачі.');
    }
  }

  Future<int> updateTask(TaskItem task) async {
    if (task.id == null) {
      throw const AuditException('Неможливо оновити задачу без ID.');
    }
    try {
      final db = await _db.database;
      return await db.update(
        DbConstants.tableTasks,
        task.toMap(),
        where: '${DbConstants.colTaskId} = ?',
        whereArgs: [task.id],
      );
    } catch (e) {
      debugPrint('updateTask error: $e');
      throw const AuditException('Не вдалося оновити задачу.');
    }
  }

  Future<int> deleteTask(int id) async {
    try {
      final db = await _db.database;
      return await db.delete(
        DbConstants.tableTasks,
        where: '${DbConstants.colTaskId} = ?',
        whereArgs: [id],
      );
    } catch (e) {
      debugPrint('deleteTask error: $e');
      throw const AuditException('Не вдалося видалити задачу.');
    }
  }

  Future<void> seedDemoData() async {
    try {
      final existingUsers = await getAllUsers();
      final existingTasks = await getAllTasksWithAssignee();
      if (existingUsers.isNotEmpty || existingTasks.isNotEmpty) return;

      final previousActor = await getCurrentActor();

      await setCurrentActor('admin');
      final olenaId = await insertUser(
        const AppUser(
          name: 'Олександр Олександрович',
          email: 'oleksandr@gmail.com',
          role: 'Admin',
        ),
      );
      final andriyId = await insertUser(
        const AppUser(
          name: 'Андрій Мельник',
          email: 'andriy@gmail.com',
          role: 'Developer',
        ),
      );
      final irynaId = await insertUser(
        const AppUser(
          name: 'Ірина Шевченко',
          email: 'iryna@gmail.com',
          role: 'Analyst',
        ),
      );

      await setCurrentActor('manager');
      final task1Id = await insertTask(
        TaskItem(
          title: 'Налаштувати тригери аудиту',
          status: AppConstants.taskStatusOpen,
          priority: AppConstants.priorityHigh,
          assigneeId: andriyId,
        ),
      );
      await insertTask(
        TaskItem(
          title: 'Перевірити індекси журналу',
          status: AppConstants.taskStatusInProgress,
          priority: AppConstants.priorityMedium,
          assigneeId: irynaId,
        ),
      );
      final tempTaskId = await insertTask(
        TaskItem(
          title: 'Тимчасова тестова задача',
          status: AppConstants.taskStatusOpen,
          priority: AppConstants.priorityLow,
          assigneeId: olenaId,
        ),
      );

      await setCurrentActor('editor');
      await updateTask(
        TaskItem(
          id: task1Id,
          title: 'Налаштувати тригери аудиту',
          status: AppConstants.taskStatusDone,
          priority: AppConstants.priorityHigh,
          assigneeId: andriyId,
        ),
      );
      await deleteTask(tempTaskId);

      await setCurrentActor(previousActor);
    } catch (e) {
      debugPrint('seedDemoData error: $e');
      throw const AuditException('Не вдалося заповнити демо-дані.');
    }
  }
}