import 'package:flutter/material.dart';

import '../constants/app_constants.dart';
import '../constants/db_constants.dart';
import '../models/app_user.dart';
import '../models/task_item.dart';

class DataTab extends StatelessWidget {
  final int activeSection;
  final List<AppUser> users;
  final List<TaskWithAssignee> tasks;
  final ValueChanged<int> onSectionChanged;
  final VoidCallback onAddUser;
  final VoidCallback onAddTask;
  final VoidCallback onSeedDemoData;
  final ValueChanged<AppUser> onEditUser;
  final ValueChanged<AppUser> onDeleteUser;
  final void Function(String tableName, int recordId, String label)
      onShowRecordHistory;
  final ValueChanged<TaskItem> onEditTask;
  final ValueChanged<TaskItem> onCycleTaskStatus;
  final ValueChanged<TaskItem> onDeleteTask;

  const DataTab({
    super.key,
    required this.activeSection,
    required this.users,
    required this.tasks,
    required this.onSectionChanged,
    required this.onAddUser,
    required this.onAddTask,
    required this.onSeedDemoData,
    required this.onEditUser,
    required this.onDeleteUser,
    required this.onShowRecordHistory,
    required this.onEditTask,
    required this.onCycleTaskStatus,
    required this.onDeleteTask,
  });

  Color _taskStatusColor(String status) {
    switch (status) {
      case AppConstants.taskStatusDone:
        return Colors.green.shade700;
      case AppConstants.taskStatusInProgress:
        return Colors.blue.shade700;
      default:
        return Colors.orange.shade800;
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: SizedBox(
            width: double.infinity,
            child: SegmentedButton<int>(
              segments: [
                ButtonSegment<int>(
                  value: 0,
                  icon: const Icon(Icons.people_outline),
                  label: Text('Користувачі ${users.length}'),
                ),
                ButtonSegment<int>(
                  value: 1,
                  icon: const Icon(Icons.task_alt_outlined),
                  label: Text('Задачі ${tasks.length}'),
                ),
              ],
              selected: {activeSection},
              onSelectionChanged: (selection) {
                onSectionChanged(selection.first);
              },
            ),
          ),
        ),
        Expanded(
          child: activeSection == 0
              ? _buildUsersList(context, colorScheme)
              : _buildTasksList(context, colorScheme),
        ),
      ],
    );
  }

  Widget _buildUsersList(BuildContext context, ColorScheme colorScheme) {
    if (users.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.people_outline,
                size: 68,
                color: colorScheme.outline,
              ),
              const SizedBox(height: 16),
              Text(
                'Користувачів поки що немає',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              Text(
                'Додайте користувача або заповніть демо-дані. Усі зміни автоматично фіксуються тригерами в журналі аудиту.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
              ),
              const SizedBox(height: 20),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                alignment: WrapAlignment.center,
                children: [
                  FilledButton.icon(
                    onPressed: onAddUser,
                    icon: const Icon(Icons.person_add_outlined),
                    label: const Text('Додати користувача'),
                  ),
                  OutlinedButton.icon(
                    onPressed: onSeedDemoData,
                    icon: const Icon(Icons.auto_awesome),
                    label: const Text('Заповнити демо-даними'),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 88),
      itemCount: users.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final user = users[index];
        return Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: colorScheme.outlineVariant),
          ),
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 6,
            ),
            leading: CircleAvatar(
              backgroundColor: colorScheme.primaryContainer,
              foregroundColor: colorScheme.onPrimaryContainer,
              child: Text(
                user.name.isNotEmpty ? user.name[0].toUpperCase() : '?',
              ),
            ),
            title: Text(
              user.name,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Wrap(
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(user.email),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: colorScheme.secondaryContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      user.role,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: colorScheme.onSecondaryContainer,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: 'Історія змін',
                  icon: const Icon(Icons.history),
                  onPressed: user.id == null
                      ? null
                      : () => onShowRecordHistory(
                            DbConstants.tableUsers,
                            user.id!,
                            user.name,
                          ),
                ),
                IconButton(
                  tooltip: 'Редагувати',
                  icon: const Icon(Icons.edit_outlined),
                  onPressed: () => onEditUser(user),
                ),
                IconButton(
                  tooltip: 'Видалити',
                  icon: Icon(
                    Icons.delete_outline,
                    color: colorScheme.error,
                  ),
                  onPressed: () => onDeleteUser(user),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildTasksList(BuildContext context, ColorScheme colorScheme) {
    if (tasks.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.task_alt_outlined,
                size: 68,
                color: colorScheme.outline,
              ),
              const SizedBox(height: 16),
              Text(
                'Задач поки що немає',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              Text(
                'Додайте задачу або заповніть демо-дані для відстеження подій у журналі аудиту.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
              ),
              const SizedBox(height: 20),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                alignment: WrapAlignment.center,
                children: [
                  FilledButton.icon(
                    onPressed: onAddTask,
                    icon: const Icon(Icons.add_task),
                    label: const Text('Додати задачу'),
                  ),
                  OutlinedButton.icon(
                    onPressed: onSeedDemoData,
                    icon: const Icon(Icons.auto_awesome),
                    label: const Text('Заповнити демо-даними'),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 88),
      itemCount: tasks.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final item = tasks[index];
        final task = item.task;
        final statusColor = _taskStatusColor(task.status);

        return Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: colorScheme.outlineVariant),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        task.title,
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(fontWeight: FontWeight.w600),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Історія змін',
                      icon: const Icon(Icons.history),
                      onPressed: task.id == null
                          ? null
                          : () => onShowRecordHistory(
                                DbConstants.tableTasks,
                                task.id!,
                                task.title,
                              ),
                    ),
                    IconButton(
                      tooltip: 'Редагувати',
                      icon: const Icon(Icons.edit_outlined),
                      onPressed: () => onEditTask(task),
                    ),
                    IconButton(
                      tooltip: 'Видалити',
                      icon: Icon(
                        Icons.delete_outline,
                        color: colorScheme.error,
                      ),
                      onPressed: () => onDeleteTask(task),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    ActionChip(
                      avatar: Icon(
                        Icons.sync,
                        size: 16,
                        color: statusColor,
                      ),
                      label: Text(
                        AppConstants.taskStatusLabel(task.status),
                        style: TextStyle(
                          color: statusColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      onPressed: () => onCycleTaskStatus(task),
                    ),
                    Chip(
                      label: Text(
                        'Пріоритет: ${AppConstants.priorityLabel(task.priority)}',
                      ),
                    ),
                    if (item.assigneeName != null)
                      Chip(
                        avatar: const Icon(Icons.person_outline, size: 16),
                        label: Text(item.assigneeName!),
                      ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
