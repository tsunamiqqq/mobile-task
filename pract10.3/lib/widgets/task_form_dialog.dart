import 'package:flutter/material.dart';

import '../constants/app_constants.dart';
import '../models/app_user.dart';
import '../models/task_item.dart';

class TaskFormDialog extends StatefulWidget {
  final List<AppUser> users;
  final TaskItem? existingTask;

  const TaskFormDialog({
    super.key,
    required this.users,
    this.existingTask,
  });

  @override
  State<TaskFormDialog> createState() => _TaskFormDialogState();
}

class _TaskFormDialogState extends State<TaskFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late String _selectedStatus;
  late String _selectedPriority;
  int? _selectedAssigneeId;

  bool get _isEditing => widget.existingTask != null;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(
      text: widget.existingTask?.title ?? '',
    );
    _selectedStatus = widget.existingTask?.status ?? AppConstants.taskStatusOpen;
    _selectedPriority =
        widget.existingTask?.priority ?? AppConstants.priorityMedium;
    final existingAssignee = widget.existingTask?.assigneeId;
    if (existingAssignee != null &&
        widget.users.any((u) => u.id == existingAssignee)) {
      _selectedAssigneeId = existingAssignee;
    } else {
      _selectedAssigneeId = null;
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;

    Navigator.of(context).pop(
      TaskItem(
        id: widget.existingTask?.id,
        title: _titleController.text.trim(),
        status: _selectedStatus,
        priority: _selectedPriority,
        assigneeId: _selectedAssigneeId,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(_isEditing ? 'Редагувати задачу' : 'Нова задача'),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _titleController,
                  autofocus: true,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Назва задачі *',
                    hintText: 'Наприклад: Перевірити тригери',
                    prefixIcon: Icon(Icons.task_alt_outlined),
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Введіть назву задачі';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _selectedStatus,
                        decoration: const InputDecoration(
                          labelText: 'Статус',
                          border: OutlineInputBorder(),
                        ),
                        items: AppConstants.taskStatuses
                            .map(
                              (status) => DropdownMenuItem<String>(
                                value: status,
                                child: Text(AppConstants.taskStatusLabel(status)),
                              ),
                            )
                            .toList(),
                        onChanged: (value) {
                          if (value != null) {
                            setState(() => _selectedStatus = value);
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _selectedPriority,
                        decoration: const InputDecoration(
                          labelText: 'Пріоритет',
                          border: OutlineInputBorder(),
                        ),
                        items: AppConstants.taskPriorities
                            .map(
                              (priority) => DropdownMenuItem<String>(
                                value: priority,
                                child:
                                    Text(AppConstants.priorityLabel(priority)),
                              ),
                            )
                            .toList(),
                        onChanged: (value) {
                          if (value != null) {
                            setState(() => _selectedPriority = value);
                          }
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<int?>(
                  initialValue: _selectedAssigneeId,
                  decoration: const InputDecoration(
                    labelText: 'Виконавець',
                    prefixIcon: Icon(Icons.person_outline),
                    border: OutlineInputBorder(),
                  ),
                  items: [
                    const DropdownMenuItem<int?>(
                      value: null,
                      child: Text('Не призначено'),
                    ),
                    ...widget.users
                        .where((u) => u.id != null)
                        .map(
                          (u) => DropdownMenuItem<int?>(
                            value: u.id,
                            child: Text(u.name),
                          ),
                        ),
                  ],
                  onChanged: (value) {
                    setState(() => _selectedAssigneeId = value);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Скасувати'),
        ),
        FilledButton(
          onPressed: _submit,
          child: Text(_isEditing ? 'Зберегти' : 'Додати'),
        ),
      ],
    );
  }
}
