import 'dart:convert';

import 'package:flutter/foundation.dart' show debugPrint;

import '../constants/app_constants.dart';
import '../constants/db_constants.dart';
import '../database/audit_database.dart';
import '../models/audit_log.dart';
import 'audit_exception.dart';

class AuditLogRepository {
  final AuditDatabase _db;

  AuditLogRepository({AuditDatabase? db}) : _db = db ?? AuditDatabase.instance;

  Future<List<AuditLog>> getAuditLogs({
    String? tableName,
    String? action,
    String? actor,
    String? searchQuery,
    DateTime? from,
    DateTime? to,
    int? limit,
    int? offset,
  }) async {
    try {
      final db = await _db.database;
      final whereClauses = <String>[];
      final whereArgs = <Object>[];

      if (tableName != null) {
        whereClauses.add('${DbConstants.colAuditTableName} = ?');
        whereArgs.add(tableName);
      }

      if (action != null) {
        whereClauses.add('${DbConstants.colAuditAction} = ?');
        whereArgs.add(action);
      }

      if (actor != null) {
        whereClauses.add('${DbConstants.colAuditChangedBy} = ?');
        whereArgs.add(actor);
      }

      if (from != null) {
        whereClauses.add('${DbConstants.colAuditChangedAt} >= ?');
        whereArgs.add(from.toUtc().toIso8601String());
      }

      if (to != null) {
        whereClauses.add('${DbConstants.colAuditChangedAt} <= ?');
        whereArgs.add(to.toUtc().toIso8601String());
      }

      final trimmed = searchQuery?.trim();
      if (trimmed != null && trimmed.isNotEmpty) {
        final pattern = '%${trimmed.toLowerCase()}%';
        whereClauses.add(
          '(LOWER(COALESCE(${DbConstants.colAuditOldValues}, \'\')) LIKE ? '
          'OR LOWER(COALESCE(${DbConstants.colAuditNewValues}, \'\')) LIKE ? '
          'OR LOWER(${DbConstants.colAuditChangedBy}) LIKE ? '
          'OR LOWER(${DbConstants.colAuditTableName}) LIKE ?)',
        );
        whereArgs.addAll([pattern, pattern, pattern, pattern]);
      }

      final maps = await db.query(
        DbConstants.tableAuditLogs,
        where: whereClauses.isEmpty ? null : whereClauses.join(' AND '),
        whereArgs: whereArgs.isEmpty ? null : whereArgs,
        orderBy:
            '${DbConstants.colAuditChangedAt} DESC, ${DbConstants.colAuditId} DESC',
        limit: limit,
        offset: offset,
      );

      return maps.map(AuditLog.fromMap).toList();
    } catch (e) {
      debugPrint('getAuditLogs error: $e');
      throw const AuditException('Не вдалося завантажити журнал аудиту.');
    }
  }

  Future<List<AuditLog>> getRecordHistory(
    String tableName,
    int recordId,
  ) async {
    try {
      final db = await _db.database;
      final maps = await db.query(
        DbConstants.tableAuditLogs,
        where:
            '${DbConstants.colAuditTableName} = ? AND ${DbConstants.colAuditRecordId} = ?',
        whereArgs: [tableName, recordId],
        orderBy:
            '${DbConstants.colAuditChangedAt} DESC, ${DbConstants.colAuditId} DESC',
      );
      return maps.map(AuditLog.fromMap).toList();
    } catch (e) {
      debugPrint('getRecordHistory error: $e');
      throw const AuditException('Не вдалося завантажити історію запису.');
    }
  }

  Future<AuditStats> getAuditStats() async {
    try {
      final db = await _db.database;

      final actionRows = await db.rawQuery('''
        SELECT
          COUNT(*) AS ${DbConstants.aliasTotal},
          SUM(CASE WHEN ${DbConstants.colAuditAction} = '${AppConstants.actionInsert}' THEN 1 ELSE 0 END) AS ${DbConstants.aliasInserts},
          SUM(CASE WHEN ${DbConstants.colAuditAction} = '${AppConstants.actionUpdate}' THEN 1 ELSE 0 END) AS ${DbConstants.aliasUpdates},
          SUM(CASE WHEN ${DbConstants.colAuditAction} = '${AppConstants.actionDelete}' THEN 1 ELSE 0 END) AS ${DbConstants.aliasDeletes}
        FROM ${DbConstants.tableAuditLogs}
      ''');

      final tableRows = await db.rawQuery('''
        SELECT ${DbConstants.colAuditTableName}, COUNT(*) AS ${DbConstants.aliasCount}
        FROM ${DbConstants.tableAuditLogs}
        GROUP BY ${DbConstants.colAuditTableName}
        ORDER BY ${DbConstants.aliasCount} DESC
      ''');

      final actorRows = await db.rawQuery('''
        SELECT ${DbConstants.colAuditChangedBy}, COUNT(*) AS ${DbConstants.aliasCount}
        FROM ${DbConstants.tableAuditLogs}
        GROUP BY ${DbConstants.colAuditChangedBy}
        ORDER BY ${DbConstants.aliasCount} DESC
      ''');

      final summary = actionRows.first;
      return AuditStats(
        totalLogs: (summary[DbConstants.aliasTotal] as num?)?.toInt() ?? 0,
        insertCount: (summary[DbConstants.aliasInserts] as num?)?.toInt() ?? 0,
        updateCount: (summary[DbConstants.aliasUpdates] as num?)?.toInt() ?? 0,
        deleteCount: (summary[DbConstants.aliasDeletes] as num?)?.toInt() ?? 0,
        byTable: {
          for (final row in tableRows)
            row[DbConstants.colAuditTableName] as String:
                (row[DbConstants.aliasCount] as num).toInt(),
        },
        byActor: {
          for (final row in actorRows)
            row[DbConstants.colAuditChangedBy] as String:
                (row[DbConstants.aliasCount] as num).toInt(),
        },
      );
    } catch (e) {
      debugPrint('getAuditStats error: $e');
      throw const AuditException('Не вдалося завантажити статистику аудиту.');
    }
  }

  Future<List<TriggerInfo>> getActiveTriggers() async {
    try {
      final db = await _db.database;
      final rows = await db.rawQuery(
        "SELECT name, tbl_name, sql FROM sqlite_master WHERE type = 'trigger' ORDER BY tbl_name ASC, name ASC",
      );
      return rows.map(TriggerInfo.fromMap).toList();
    } catch (e) {
      debugPrint('getActiveTriggers error: $e');
      throw const AuditException('Не вдалося отримати список тригерів.');
    }
  }

  Future<String> exportAuditLogsJson({
    String? tableName,
    String? action,
  }) async {
    final logs = await getAuditLogs(tableName: tableName, action: action);
    const encoder = JsonEncoder.withIndent('  ');
    return encoder.convert({
      'exportedAt': DateTime.now().toUtc().toIso8601String(),
      'total': logs.length,
      'logs': logs.map((l) => l.toExportMap()).toList(),
    });
  }

  Future<int> clearAllLogs() async {
    try {
      final db = await _db.database;
      return await db.delete(DbConstants.tableAuditLogs);
    } catch (e) {
      debugPrint('clearAllLogs error: $e');
      throw const AuditException('Не вдалося очистити журнал аудиту.');
    }
  }
}
