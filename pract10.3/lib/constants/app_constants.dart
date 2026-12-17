abstract final class AppConstants {
  static const String appTitle = 'Система аудиту БД';

  static const String actionInsert = 'INSERT';
  static const String actionUpdate = 'UPDATE';
  static const String actionDelete = 'DELETE';

  static const String defaultActor = 'admin';
  static const List<String> availableActors = ['admin', 'manager', 'editor'];

  static const List<String> userRoles = ['Admin', 'Manager', 'Developer', 'Analyst'];

  static const String taskStatusOpen = 'open';
  static const String taskStatusInProgress = 'in_progress';
  static const String taskStatusDone = 'done';

  static const List<String> taskStatuses = [
    taskStatusOpen,
    taskStatusInProgress,
    taskStatusDone,
  ];

  static const String priorityLow = 'low';
  static const String priorityMedium = 'medium';
  static const String priorityHigh = 'high';

  static const List<String> taskPriorities = [
    priorityLow,
    priorityMedium,
    priorityHigh,
  ];

  static String taskStatusLabel(String status) {
    switch (status) {
      case taskStatusOpen:
        return 'Відкрито';
      case taskStatusInProgress:
        return 'В роботі';
      case taskStatusDone:
        return 'Виконано';
      default:
        return status;
    }
  }

  static String priorityLabel(String priority) {
    switch (priority) {
      case priorityLow:
        return 'Низький';
      case priorityMedium:
        return 'Середній';
      case priorityHigh:
        return 'Високий';
      default:
        return priority;
    }
  }

  static String tableLabel(String tableName) {
    switch (tableName) {
      case 'users':
        return 'Користувачі';
      case 'tasks':
        return 'Задачі';
      default:
        return tableName;
    }
  }

  static String fieldLabel(String field) {
    switch (field) {
      case 'name':
        return 'Імʼя';
      case 'email':
        return 'Email';
      case 'role':
        return 'Роль';
      case 'title':
        return 'Назва';
      case 'status':
        return 'Статус';
      case 'priority':
        return 'Пріоритет';
      case 'assigneeId':
        return 'Виконавець ID';
      default:
        return field;
    }
  }
}
