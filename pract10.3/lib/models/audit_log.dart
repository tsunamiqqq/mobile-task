import 'dart:convert';

import '../constants/db_constants.dart';

class FieldChange {
  final String field;
  final dynamic oldValue;
  final dynamic newValue;

  const FieldChange({
    required this.field,
    required this.oldValue,
    required this.newValue,
  });
}

class AuditLog {
  final int? id;
  final String tableName;
  final int recordId;
  final String action;
  final String? rawOldValues;
  final String? rawNewValues;
  final Map<String, dynamic>? oldValues;
  final Map<String, dynamic>? newValues;
  final String changedBy;
  final DateTime changedAt;

  const AuditLog({
    this.id,
    required this.tableName,
    required this.recordId,
    required this.action,
    required this.rawOldValues,
    required this.rawNewValues,
    required this.oldValues,
    required this.newValues,
    required this.changedBy,
    required this.changedAt,
  });

  List<FieldChange> get changedFields {
    final changes = <FieldChange>[];
    if (oldValues != null && newValues != null) {
      final keys = {...oldValues!.keys, ...newValues!.keys};
      for (final key in keys) {
        if (key == 'id') continue;
        final before = oldValues![key];
        final after = newValues![key];
        if (before != after) {
          changes.add(
            FieldChange(field: key, oldValue: before, newValue: after),
          );
        }
      }
    }
    return changes;
  }

  Map<String, dynamic> toExportMap() {
    return {
      'id': id,
      'tableName': tableName,
      'recordId': recordId,
      'action': action,
      'oldValues': oldValues,
      'newValues': newValues,
      'changedBy': changedBy,
      'changedAt': changedAt.toUtc().toIso8601String(),
    };
  }

  static Map<String, dynamic>? _decodeJson(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    final decoded = jsonDecode(raw);
    if (decoded is Map<String, dynamic>) {
      return decoded;
    }
    return null;
  }

  factory AuditLog.fromMap(Map<String, dynamic> map) {
    final rawOld = map[DbConstants.colAuditOldValues] as String?;
    final rawNew = map[DbConstants.colAuditNewValues] as String?;
    return AuditLog(
      id: map[DbConstants.colAuditId] as int?,
      tableName: map[DbConstants.colAuditTableName] as String,
      recordId: (map[DbConstants.colAuditRecordId] as num).toInt(),
      action: map[DbConstants.colAuditAction] as String,
      rawOldValues: rawOld,
      rawNewValues: rawNew,
      oldValues: _decodeJson(rawOld),
      newValues: _decodeJson(rawNew),
      changedBy: map[DbConstants.colAuditChangedBy] as String,
      changedAt:
          DateTime.parse(map[DbConstants.colAuditChangedAt] as String).toLocal(),
    );
  }
}

class AuditStats {
  final int totalLogs;
  final int insertCount;
  final int updateCount;
  final int deleteCount;
  final Map<String, int> byTable;
  final Map<String, int> byActor;

  const AuditStats({
    required this.totalLogs,
    required this.insertCount,
    required this.updateCount,
    required this.deleteCount,
    required this.byTable,
    required this.byActor,
  });

  static const empty = AuditStats(
    totalLogs: 0,
    insertCount: 0,
    updateCount: 0,
    deleteCount: 0,
    byTable: {},
    byActor: {},
  );
}

class TriggerInfo {
  final String name;
  final String tableName;
  final String sql;

  const TriggerInfo({
    required this.name,
    required this.tableName,
    required this.sql,
  });

  factory TriggerInfo.fromMap(Map<String, dynamic> map) {
    return TriggerInfo(
      name: map['name'] as String,
      tableName: map['tbl_name'] as String,
      sql: (map['sql'] as String?) ?? '',
    );
  }
}
