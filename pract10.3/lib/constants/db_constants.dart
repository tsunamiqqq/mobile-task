abstract final class DbConstants {
  static const String databaseName = 'audit_system.db';
  static const int databaseVersion = 1;

  static const String pragmaForeignKeysOn = 'PRAGMA foreign_keys = ON';

  static const String tableUsers = 'users';
  static const String tableTasks = 'tasks';
  static const String tableAuditLogs = 'audit_logs';
  static const String tableAuditContext = 'audit_context';

  static const String colUserId = 'id';
  static const String colUserName = 'name';
  static const String colUserEmail = 'email';
  static const String colUserRole = 'role';

  static const String colTaskId = 'id';
  static const String colTaskTitle = 'title';
  static const String colTaskStatus = 'status';
  static const String colTaskPriority = 'priority';
  static const String colTaskAssigneeId = 'assigneeId';

  static const String colContextId = 'id';
  static const String colContextActor = 'actor';

  static const String colAuditId = 'id';
  static const String colAuditTableName = 'tableName';
  static const String colAuditRecordId = 'recordId';
  static const String colAuditAction = 'action';
  static const String colAuditOldValues = 'oldValues';
  static const String colAuditNewValues = 'newValues';
  static const String colAuditChangedBy = 'changedBy';
  static const String colAuditChangedAt = 'changedAt';

  static const String idxAuditTable = 'idx_audit_table';
  static const String idxAuditAction = 'idx_audit_action';
  static const String idxAuditChangedAt = 'idx_audit_changed_at';
  static const String idxAuditRecord = 'idx_audit_record';
  static const String idxTasksAssignee = 'idx_tasks_assignee';

  static const String trgUsersInsert = 'trg_users_insert';
  static const String trgUsersUpdate = 'trg_users_update';
  static const String trgUsersDelete = 'trg_users_delete';
  static const String trgTasksInsert = 'trg_tasks_insert';
  static const String trgTasksUpdate = 'trg_tasks_update';
  static const String trgTasksDelete = 'trg_tasks_delete';

  static const String aliasAssigneeName = 'assigneeName';
  static const String aliasTotal = 'total';
  static const String aliasInserts = 'inserts';
  static const String aliasUpdates = 'updates';
  static const String aliasDeletes = 'deletes';
  static const String aliasCount = 'cnt';
}