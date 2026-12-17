import 'package:flutter/material.dart';

import '../constants/app_constants.dart';
import '../constants/db_constants.dart';
import '../models/audit_log.dart';
import '../utils/formatters.dart';
import '../widgets/audit_detail_dialog.dart';

class AuditLogsTab extends StatelessWidget {
  final List<AuditLog> logs;
  final TextEditingController searchController;
  final String? selectedTableFilter;
  final String? selectedActionFilter;
  final ValueChanged<String> onSearchChanged;
  final ValueChanged<String?> onTableFilterChanged;
  final ValueChanged<String?> onActionFilterChanged;

  const AuditLogsTab({
    super.key,
    required this.logs,
    required this.searchController,
    required this.selectedTableFilter,
    required this.selectedActionFilter,
    required this.onSearchChanged,
    required this.onTableFilterChanged,
    required this.onActionFilterChanged,
  });

  Color _actionColor(BuildContext context, String action) {
    final colors = Theme.of(context).colorScheme;
    switch (action) {
      case AppConstants.actionInsert:
        return Colors.green.shade700;
      case AppConstants.actionUpdate:
        return Colors.blue.shade700;
      case AppConstants.actionDelete:
        return colors.error;
      default:
        return colors.primary;
    }
  }

  String _buildSummary(AuditLog log) {
    if (log.action == AppConstants.actionUpdate) {
      final changes = log.changedFields;
      if (changes.isNotEmpty) {
        return changes
            .map(
              (c) =>
                  '${AppConstants.fieldLabel(c.field)}: ${c.oldValue ?? "null"} > ${c.newValue ?? "null"}',
            )
            .join('\n');
      }
    }
    if (log.action == AppConstants.actionInsert && log.newValues != null) {
      final map = log.newValues!;
      return map.entries
          .where((e) => e.key != 'id')
          .map((e) => '${AppConstants.fieldLabel(e.key)}: ${e.value ?? "null"}')
          .join('. ');
    }
    if (log.action == AppConstants.actionDelete && log.oldValues != null) {
      final map = log.oldValues!;
      return map.entries
          .where((e) => e.key != 'id')
          .map((e) => '${AppConstants.fieldLabel(e.key)}: ${e.value ?? "null"}')
          .join('. ');
    }
    return '';
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: TextField(
            controller: searchController,
            onChanged: onSearchChanged,
            decoration: InputDecoration(
              hintText: 'Пошук у журналі аудиту...',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: searchController.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        searchController.clear();
                        onSearchChanged('');
                      },
                    )
                  : null,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              isDense: true,
            ),
          ),
        ),
        SizedBox(
          height: 44,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: [
              FilterChip(
                label: const Text('Усі таблиці'),
                selected: selectedTableFilter == null,
                onSelected: (_) => onTableFilterChanged(null),
              ),
              const SizedBox(width: 8),
              FilterChip(
                label: const Text('users'),
                selected: selectedTableFilter == DbConstants.tableUsers,
                onSelected: (_) => onTableFilterChanged(DbConstants.tableUsers),
              ),
              const SizedBox(width: 8),
              FilterChip(
                label: const Text('tasks'),
                selected: selectedTableFilter == DbConstants.tableTasks,
                onSelected: (_) => onTableFilterChanged(DbConstants.tableTasks),
              ),
              const SizedBox(width: 14),
              FilterChip(
                label: const Text('Усі дії'),
                selected: selectedActionFilter == null,
                onSelected: (_) => onActionFilterChanged(null),
              ),
              const SizedBox(width: 8),
              FilterChip(
                label: const Text('INSERT'),
                selected: selectedActionFilter == AppConstants.actionInsert,
                onSelected: (_) =>
                    onActionFilterChanged(AppConstants.actionInsert),
              ),
              const SizedBox(width: 8),
              FilterChip(
                label: const Text('UPDATE'),
                selected: selectedActionFilter == AppConstants.actionUpdate,
                onSelected: (_) =>
                    onActionFilterChanged(AppConstants.actionUpdate),
              ),
              const SizedBox(width: 8),
              FilterChip(
                label: const Text('DELETE'),
                selected: selectedActionFilter == AppConstants.actionDelete,
                onSelected: (_) =>
                    onActionFilterChanged(AppConstants.actionDelete),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Expanded(
          child: logs.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.fact_check_outlined,
                          size: 64,
                          color: colorScheme.outline,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Записів аудиту не знайдено',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Додайте, змініть або видаліть дані на першій вкладці - тригери автоматично запишуть подію.',
                          textAlign: TextAlign.center,
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(color: colorScheme.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
                  itemCount: logs.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final log = logs[index];
                    final actionColor = _actionColor(context, log.action);
                    final summary = _buildSummary(log);

                    return Card(
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: BorderSide(color: colorScheme.outlineVariant),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: () {
                          showDialog<void>(
                            context: context,
                            builder: (_) => AuditDetailDialog(log: log),
                          );
                        },
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color:
                                          actionColor.withValues(alpha: 0.14),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      log.action,
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                        color: actionColor,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: colorScheme.secondaryContainer,
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      '${log.tableName} #${log.recordId}',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: colorScheme.onSecondaryContainer,
                                      ),
                                    ),
                                  ),
                                  const Spacer(),
                                  Text(
                                    log.changedBy,
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall
                                        ?.copyWith(fontWeight: FontWeight.w600),
                                  ),
                                ],
                              ),
                              if (summary.isNotEmpty) ...[
                                const SizedBox(height: 10),
                                Text(
                                  summary,
                                  style: Theme.of(context).textTheme.bodyMedium,
                                ),
                              ],
                              const SizedBox(height: 8),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    Formatters.formatDateTime(log.changedAt),
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall
                                        ?.copyWith(
                                          color: colorScheme.onSurfaceVariant,
                                        ),
                                  ),
                                  Text(
                                    'Подія #${log.id}',
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall
                                        ?.copyWith(
                                          color: colorScheme.onSurfaceVariant,
                                        ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
