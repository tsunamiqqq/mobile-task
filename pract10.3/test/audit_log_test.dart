import 'dart:convert';

import 'package:audit_log_system/constants/app_constants.dart';
import 'package:audit_log_system/constants/db_constants.dart';
import 'package:audit_log_system/database/audit_database.dart';
import 'package:audit_log_system/models/app_user.dart';
import 'package:audit_log_system/models/task_item.dart';
import 'package:audit_log_system/repositories/audit_log_repository.dart';
import 'package:audit_log_system/repositories/data_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  late AuditDatabase testDb;
  late DataRepository dataRepo;
  late AuditLogRepository auditRepo;

  setUp(() {
    testDb = AuditDatabase.forTesting(inMemoryDatabasePath);
    dataRepo = DataRepository(db: testDb);
    auditRepo = AuditLogRepository(db: testDb);
  });

  tearDown(() async {
    await testDb.close();
  });

  test('БД створює 6 тригерів, 5 індексів та вмикає foreign_keys', () async {
    final db = await testDb.database;

    final fkResult = await db.rawQuery('PRAGMA foreign_keys');
    expect(fkResult.first.values.first, 1);

    final triggers = await auditRepo.getActiveTriggers();
    final triggerNames = triggers.map((t) => t.name).toSet();
    expect(triggerNames.length, 6);
    expect(triggerNames, contains(DbConstants.trgUsersInsert));
    expect(triggerNames, contains(DbConstants.trgUsersUpdate));
    expect(triggerNames, contains(DbConstants.trgUsersDelete));
    expect(triggerNames, contains(DbConstants.trgTasksInsert));
    expect(triggerNames, contains(DbConstants.trgTasksUpdate));
    expect(triggerNames, contains(DbConstants.trgTasksDelete));

    final indexes = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type = 'index'",
    );
    final indexNames = indexes.map((r) => r['name']).toSet();
    expect(indexNames, contains(DbConstants.idxAuditTable));
    expect(indexNames, contains(DbConstants.idxAuditAction));
    expect(indexNames, contains(DbConstants.idxAuditChangedAt));
    expect(indexNames, contains(DbConstants.idxAuditRecord));
    expect(indexNames, contains(DbConstants.idxTasksAssignee));
  });

  test('Тригери автоматично логують INSERT, UPDATE, DELETE та зміну оператора', () async {
    await dataRepo.setCurrentActor('admin');
    final userId = await dataRepo.insertUser(
      const AppUser(
        name: 'Олена Коваленко',
        email: 'olena@gmail.com',
        role: 'Developer',
      ),
    );

    await dataRepo.setCurrentActor('manager');
    await dataRepo.updateUser(
      AppUser(
        id: userId,
        name: 'Олена Коваленко',
        email: 'olena@gmail.com',
        role: 'Admin',
      ),
    );

    await dataRepo.updateUser(
      AppUser(
        id: userId,
        name: 'Олена Коваленко',
        email: 'olena@gmail.com',
        role: 'Admin',
      ),
    );

    await dataRepo.setCurrentActor('editor');
    await dataRepo.deleteUser(userId);

    final history = await auditRepo.getRecordHistory(
      DbConstants.tableUsers,
      userId,
    );
    expect(history.length, 3);

    final deleteLog = history[0];
    expect(deleteLog.action, AppConstants.actionDelete);
    expect(deleteLog.changedBy, 'editor');
    expect(deleteLog.oldValues!['role'], 'Admin');
    expect(deleteLog.newValues, isNull);

    final updateLog = history[1];
    expect(updateLog.action, AppConstants.actionUpdate);
    expect(updateLog.changedBy, 'manager');
    expect(updateLog.changedFields.length, 1);
    expect(updateLog.changedFields.first.field, 'role');
    expect(updateLog.changedFields.first.oldValue, 'Developer');
    expect(updateLog.changedFields.first.newValue, 'Admin');

    final insertLog = history[2];
    expect(insertLog.action, AppConstants.actionInsert);
    expect(insertLog.changedBy, 'admin');
    expect(insertLog.oldValues, isNull);
    expect(insertLog.newValues!['email'], 'olena@example.com');
  });

  test('Фільтрація журналу аудиту, пошук, статистика та експорт JSON', () async {
    await dataRepo.setCurrentActor('admin');
    final userId = await dataRepo.insertUser(
      const AppUser(
        name: 'Андрій Мельник',
        email: 'andriy@gmail.com',
        role: 'Developer',
      ),
    );

    await dataRepo.setCurrentActor('manager');
    final taskId = await dataRepo.insertTask(
      TaskItem(
        title: 'Перевірити тригери',
        status: AppConstants.taskStatusOpen,
        priority: AppConstants.priorityHigh,
        assigneeId: userId,
      ),
    );

    await dataRepo.updateTask(
      TaskItem(
        id: taskId,
        title: 'Перевірити тригери',
        status: AppConstants.taskStatusDone,
        priority: AppConstants.priorityHigh,
        assigneeId: userId,
      ),
    );

    await dataRepo.deleteTask(taskId);

    final taskLogs = await auditRepo.getAuditLogs(
      tableName: DbConstants.tableTasks,
    );
    expect(taskLogs.length, 3);

    final updatesOnly = await auditRepo.getAuditLogs(
      action: AppConstants.actionUpdate,
    );
    expect(updatesOnly.length, 1);
    expect(updatesOnly.first.changedFields.first.newValue, 'done');

    final searched = await auditRepo.getAuditLogs(searchQuery: 'andriy');
    expect(searched.length, 1);
    expect(searched.first.tableName, DbConstants.tableUsers);

    final stats = await auditRepo.getAuditStats();
    expect(stats.totalLogs, 4);
    expect(stats.insertCount, 2);
    expect(stats.updateCount, 1);
    expect(stats.deleteCount, 1);
    expect(stats.byTable[DbConstants.tableTasks], 3);
    expect(stats.byActor['manager'], 3);

    final exported = await auditRepo.exportAuditLogsJson();
    final parsed = jsonDecode(exported) as Map<String, dynamic>;
    expect(parsed['total'], 4);

    final cleared = await auditRepo.clearAllLogs();
    expect(cleared, 4);
    expect(await auditRepo.getAuditLogs(), isEmpty);
  });
}
