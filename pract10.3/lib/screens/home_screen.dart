import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../constants/app_constants.dart';
import '../models/app_user.dart';
import '../models/audit_log.dart';
import '../models/task_item.dart';
import '../repositories/audit_log_repository.dart';
import '../repositories/data_repository.dart';
import '../widgets/record_history_dialog.dart';
import '../widgets/task_form_dialog.dart';
import '../widgets/user_form_dialog.dart';
import 'audit_logs_tab.dart';
import 'audit_stats_tab.dart';
import 'data_tab.dart';

class HomeScreen extends StatefulWidget {
  final DataRepository dataRepository;
  final AuditLogRepository auditLogRepository;

  const HomeScreen({
    super.key,
    required this.dataRepository,
    required this.auditLogRepository,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedTabIndex = 0;
  int _activeDataSection = 0;
  bool _isLoading = true;

  String _currentActor = AppConstants.defaultActor;
  List<AppUser> _users = [];
  List<TaskWithAssignee> _tasks = [];
  List<AuditLog> _auditLogs = [];
  AuditStats _stats = AuditStats.empty;
  List<TriggerInfo> _triggers = [];

  final TextEditingController _searchController = TextEditingController();
  String? _selectedTableFilter;
  String? _selectedActionFilter;

  @override
  void initState() {
    super.initState();
    _loadAllData();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadAllData() async {
    try {
      final results = await Future.wait([
        widget.dataRepository.getCurrentActor(),
        widget.dataRepository.getAllUsers(),
        widget.dataRepository.getAllTasksWithAssignee(),
        widget.auditLogRepository.getAuditLogs(
          tableName: _selectedTableFilter,
          action: _selectedActionFilter,
          searchQuery: _searchController.text,
        ),
        widget.auditLogRepository.getAuditStats(),
        widget.auditLogRepository.getActiveTriggers(),
      ]);

      if (!mounted) return;
      setState(() {
        _currentActor = results[0] as String;
        _users = results[1] as List<AppUser>;
        _tasks = results[2] as List<TaskWithAssignee>;
        _auditLogs = results[3] as List<AuditLog>;
        _stats = results[4] as AuditStats;
        _triggers = results[5] as List<TriggerInfo>;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      _showMessage(e.toString(), isError: true);
    }
  }

  Future<void> _reloadAuditLogs() async {
    try {
      final logs = await widget.auditLogRepository.getAuditLogs(
        tableName: _selectedTableFilter,
        action: _selectedActionFilter,
        searchQuery: _searchController.text,
      );
      if (!mounted) return;
      setState(() => _auditLogs = logs);
    } catch (e) {
      if (!mounted) return;
      _showMessage(e.toString(), isError: true);
    }
  }

  void _showMessage(String text, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(text),
        backgroundColor: isError ? Theme.of(context).colorScheme.error : null,
      ),
    );
  }

  Future<void> _changeActor(String actor) async {
    try {
      await widget.dataRepository.setCurrentActor(actor);
      if (!mounted) return;
      setState(() => _currentActor = actor);
      _showMessage('Активний оператор: $actor.');
    } catch (e) {
      _showMessage(e.toString(), isError: true);
    }
  }

  Future<void> _addOrEditUser({AppUser? existing}) async {
    final result = await showDialog<AppUser>(
      context: context,
      builder: (_) => UserFormDialog(existingUser: existing),
    );
    if (result == null) return;

    try {
      if (existing == null) {
        await widget.dataRepository.insertUser(result);
        _showMessage('Користувача ${result.name} додано.');
      } else {
        await widget.dataRepository.updateUser(result);
        _showMessage('Користувача ${result.name} оновлено.');
      }
      await _loadAllData();
    } catch (e) {
      _showMessage(e.toString(), isError: true);
    }
  }

  Future<void> _deleteUser(AppUser user) async {
    if (user.id == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Видалити користувача?'),
        content: Text('Ви впевнені, що хочете видалити ${user.name}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Скасувати'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Theme.of(context).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Видалити'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await widget.dataRepository.deleteUser(user.id!);
      _showMessage('Користувача ${user.name} видалено.');
      await _loadAllData();
    } catch (e) {
      _showMessage(e.toString(), isError: true);
    }
  }

  Future<void> _addOrEditTask({TaskItem? existing}) async {
    final result = await showDialog<TaskItem>(
      context: context,
      builder: (_) => TaskFormDialog(
        users: _users,
        existingTask: existing,
      ),
    );
    if (result == null) return;

    try {
      if (existing == null) {
        await widget.dataRepository.insertTask(result);
        _showMessage('Задачу ${result.title} додано.');
      } else {
        await widget.dataRepository.updateTask(result);
        _showMessage('Задачу ${result.title} оновлено.');
      }
      await _loadAllData();
    } catch (e) {
      _showMessage(e.toString(), isError: true);
    }
  }

  Future<void> _cycleTaskStatus(TaskItem task) async {
    final currentIndex = AppConstants.taskStatuses.indexOf(task.status);
    final nextStatus = AppConstants
        .taskStatuses[(currentIndex + 1) % AppConstants.taskStatuses.length];
    final updated = task.copyWith(status: nextStatus);

    final index = _tasks.indexWhere((t) => t.task.id == task.id);
    if (index != -1) {
      setState(() {
        _tasks[index] = TaskWithAssignee(
          task: updated,
          assigneeName: _tasks[index].assigneeName,
        );
      });
    }

    try {
      await widget.dataRepository.updateTask(updated);
      await _loadAllData();
    } catch (e) {
      await _loadAllData();
      _showMessage(e.toString(), isError: true);
    }
  }

  Future<void> _deleteTask(TaskItem task) async {
    if (task.id == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Видалити задачу?'),
        content: Text('Ви впевнені, що хочете видалити ${task.title}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Скасувати'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Theme.of(context).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Видалити'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await widget.dataRepository.deleteTask(task.id!);
      _showMessage('Задачу ${task.title} видалено.');
      await _loadAllData();
    } catch (e) {
      _showMessage(e.toString(), isError: true);
    }
  }

  Future<void> _showRecordHistory(
    String tableName,
    int recordId,
    String label,
  ) async {
    try {
      final history =
          await widget.auditLogRepository.getRecordHistory(tableName, recordId);
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (_) => RecordHistoryDialog(title: label, history: history),
      );
    } catch (e) {
      _showMessage(e.toString(), isError: true);
    }
  }

  Future<void> _exportJson() async {
    try {
      final jsonText = await widget.auditLogRepository.exportAuditLogsJson(
        tableName: _selectedTableFilter,
        action: _selectedActionFilter,
      );
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Експорт журналу аудиту'),
          content: SizedBox(
            width: 500,
            height: 360,
            child: SingleChildScrollView(
              child: SelectableText(
                jsonText,
                style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
              ),
            ),
          ),
          actions: [
            TextButton.icon(
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: jsonText));
                if (context.mounted) {
                  Navigator.of(context).pop();
                  _showMessage('JSON скопійовано в буфер обміну.');
                }
              },
              icon: const Icon(Icons.copy, size: 18),
              label: const Text('Копіювати'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Закрити'),
            ),
          ],
        ),
      );
    } catch (e) {
      _showMessage(e.toString(), isError: true);
    }
  }

  Future<void> _clearAuditLogs() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Очистити журнал аудиту?'),
        content: const Text(
          'Усі записи в таблиці audit_logs будуть видалені. Основні дані користувачів і задач залишаться без змін.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Скасувати'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Theme.of(context).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Очистити'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      final count = await widget.auditLogRepository.clearAllLogs();
      _showMessage('Видалено записів аудиту: $count.');
      await _loadAllData();
    } catch (e) {
      _showMessage(e.toString(), isError: true);
    }
  }

  Future<void> _seedDemoData() async {
    try {
      await widget.dataRepository.seedDemoData();
      _showMessage('Демонстраційні дані додано, тригери зафіксували події.');
      await _loadAllData();
    } catch (e) {
      _showMessage(e.toString(), isError: true);
    }
  }

  String get _currentTitle {
    switch (_selectedTabIndex) {
      case 0:
        return 'Дані бази';
      case 1:
        return 'Журнал аудиту';
      case 2:
        return 'Статистика і тригери';
      default:
        return AppConstants.appTitle;
    }
  }

  Widget? _buildFloatingActionButton() {
    if (_selectedTabIndex != 0) return null;
    if (_activeDataSection == 0) {
      return FloatingActionButton.extended(
        onPressed: () => _addOrEditUser(),
        icon: const Icon(Icons.person_add_outlined),
        label: const Text('Користувач'),
      );
    }
    return FloatingActionButton.extended(
      onPressed: () => _addOrEditTask(),
      icon: const Icon(Icons.add_task),
      label: const Text('Задача'),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_currentTitle),
        actions: [
          PopupMenuButton<String>(
            tooltip: 'Змінити оператора',
            onSelected: _changeActor,
            itemBuilder: (_) => AppConstants.availableActors
                .map(
                  (actor) => PopupMenuItem<String>(
                    value: actor,
                    child: Row(
                      children: [
                        Icon(
                          actor == _currentActor
                              ? Icons.radio_button_checked
                              : Icons.radio_button_off,
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Text(actor),
                      ],
                    ),
                  ),
                )
                .toList(),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              child: Chip(
                avatar: const Icon(Icons.account_circle_outlined, size: 18),
                label: Text(_currentActor),
              ),
            ),
          ),
          if (_selectedTabIndex == 1 && _auditLogs.isNotEmpty) ...[
            IconButton(
              tooltip: 'Експорт у JSON',
              icon: const Icon(Icons.code),
              onPressed: _exportJson,
            ),
            IconButton(
              tooltip: 'Очистити журнал',
              icon: const Icon(Icons.delete_sweep_outlined),
              onPressed: _clearAuditLogs,
            ),
          ],
          if (_users.isEmpty && _tasks.isEmpty)
            IconButton(
              tooltip: 'Заповнити демо-даними',
              icon: const Icon(Icons.auto_awesome),
              onPressed: _seedDemoData,
            ),
          IconButton(
            tooltip: 'Оновити дані',
            icon: const Icon(Icons.refresh),
            onPressed: _loadAllData,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : IndexedStack(
              index: _selectedTabIndex,
              children: [
                DataTab(
                  activeSection: _activeDataSection,
                  users: _users,
                  tasks: _tasks,
                  onSectionChanged: (section) {
                    setState(() => _activeDataSection = section);
                  },
                  onAddUser: () => _addOrEditUser(),
                  onAddTask: () => _addOrEditTask(),
                  onSeedDemoData: _seedDemoData,
                  onEditUser: (u) => _addOrEditUser(existing: u),
                  onDeleteUser: _deleteUser,
                  onShowRecordHistory: _showRecordHistory,
                  onEditTask: (t) => _addOrEditTask(existing: t),
                  onCycleTaskStatus: _cycleTaskStatus,
                  onDeleteTask: _deleteTask,
                ),
                AuditLogsTab(
                  logs: _auditLogs,
                  searchController: _searchController,
                  selectedTableFilter: _selectedTableFilter,
                  selectedActionFilter: _selectedActionFilter,
                  onSearchChanged: (_) => _reloadAuditLogs(),
                  onTableFilterChanged: (table) {
                    setState(() => _selectedTableFilter = table);
                    _reloadAuditLogs();
                  },
                  onActionFilterChanged: (action) {
                    setState(() => _selectedActionFilter = action);
                    _reloadAuditLogs();
                  },
                ),
                AuditStatsTab(
                  stats: _stats,
                  triggers: _triggers,
                ),
              ],
            ),
      floatingActionButton: _buildFloatingActionButton(),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedTabIndex,
        onDestinationSelected: (index) {
          setState(() => _selectedTabIndex = index);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.table_rows_outlined),
            selectedIcon: Icon(Icons.table_rows),
            label: 'Дані',
          ),
          NavigationDestination(
            icon: Icon(Icons.fact_check_outlined),
            selectedIcon: Icon(Icons.fact_check),
            label: 'Аудит',
          ),
          NavigationDestination(
            icon: Icon(Icons.analytics_outlined),
            selectedIcon: Icon(Icons.analytics),
            label: 'Статистика',
          ),
        ],
      ),
    );
  }
}
