import '../constants/db_constants.dart';

class TaskItem {
  final int? id;
  final String title;
  final String status;
  final String priority;
  final int? assigneeId;

  const TaskItem({
    this.id,
    required this.title,
    required this.status,
    required this.priority,
    this.assigneeId,
  });

  TaskItem copyWith({
    int? id,
    String? title,
    String? status,
    String? priority,
    int? assigneeId,
    bool clearAssignee = false,
  }) {
    return TaskItem(
      id: id ?? this.id,
      title: title ?? this.title,
      status: status ?? this.status,
      priority: priority ?? this.priority,
      assigneeId: clearAssignee ? null : (assigneeId ?? this.assigneeId),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) DbConstants.colTaskId: id,
      DbConstants.colTaskTitle: title,
      DbConstants.colTaskStatus: status,
      DbConstants.colTaskPriority: priority,
      DbConstants.colTaskAssigneeId: assigneeId,
    };
  }

  factory TaskItem.fromMap(Map<String, dynamic> map) {
    return TaskItem(
      id: map[DbConstants.colTaskId] as int?,
      title: map[DbConstants.colTaskTitle] as String,
      status: map[DbConstants.colTaskStatus] as String,
      priority: map[DbConstants.colTaskPriority] as String,
      assigneeId: map[DbConstants.colTaskAssigneeId] as int?,
    );
  }
}

class TaskWithAssignee {
  final TaskItem task;
  final String? assigneeName;

  const TaskWithAssignee({
    required this.task,
    this.assigneeName,
  });

  factory TaskWithAssignee.fromMap(Map<String, dynamic> map) {
    return TaskWithAssignee(
      task: TaskItem.fromMap(map),
      assigneeName: map[DbConstants.aliasAssigneeName] as String?,
    );
  }
}
