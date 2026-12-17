import 'package:flutter/material.dart';

import '../constants/app_constants.dart';
import '../models/audit_log.dart';
import '../utils/formatters.dart';

class AuditDetailDialog extends StatelessWidget {
  final AuditLog log;

  const AuditDetailDialog({super.key, required this.log});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final changes = log.changedFields;

    return AlertDialog(
      title: Text('${log.action} ${log.tableName} #${log.recordId}'),
      content: SizedBox(
        width: 480,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Подія #${log.id}'),
              Text('Оператор: ${log.changedBy}'),
              Text('Час: ${Formatters.formatDateTime(log.changedAt)}'),
              if (changes.isNotEmpty) ...[
                const SizedBox(height: 14),
                Text(
                  'Змінені поля',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const SizedBox(height: 6),
                for (final change in changes)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text(
                      '${AppConstants.fieldLabel(change.field)}: ${change.oldValue ?? "null"} > ${change.newValue ?? "null"}',
                    ),
                  ),
              ],
              if (log.oldValues != null) ...[
                const SizedBox(height: 14),
                Text(
                  'Попередні значення',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const SizedBox(height: 6),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: SelectableText(
                    Formatters.formatJsonPretty(log.oldValues),
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
              if (log.newValues != null) ...[
                const SizedBox(height: 14),
                Text(
                  'Нові значення',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const SizedBox(height: 6),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: SelectableText(
                    Formatters.formatJsonPretty(log.newValues),
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        FilledButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Закрити'),
        ),
      ],
    );
  }
}
