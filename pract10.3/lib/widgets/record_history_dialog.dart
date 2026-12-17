import 'package:flutter/material.dart';

import '../constants/app_constants.dart';
import '../models/audit_log.dart';
import '../utils/formatters.dart';
import 'audit_detail_dialog.dart';

class RecordHistoryDialog extends StatelessWidget {
  final String title;
  final List<AuditLog> history;

  const RecordHistoryDialog({
    super.key,
    required this.title,
    required this.history,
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

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Історія: $title'),
      content: SizedBox(
        width: 460,
        child: history.isEmpty
            ? const Text('Записів в журналі аудиту немає.')
            : ListView.separated(
                shrinkWrap: true,
                itemCount: history.length,
                separatorBuilder: (_, _) => const Divider(height: 0),
                itemBuilder: (context, index) {
                  final entry = history[index];
                  final changes = entry.changedFields;
                  final summary = entry.action == AppConstants.actionUpdate &&
                          changes.isNotEmpty
                      ? changes
                          .map(
                            (c) =>
                                '${AppConstants.fieldLabel(c.field)}: ${c.oldValue ?? "null"} > ${c.newValue ?? "null"}',
                          )
                          .join(', ')
                      : 'Оператор: ${entry.changedBy}';

                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: _actionColor(context, entry.action)
                            .withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        entry.action,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: _actionColor(context, entry.action),
                        ),
                      ),
                    ),
                    title: Text(
                      summary,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 13),
                    ),
                    subtitle: Text(
                      '${entry.changedBy}. ${Formatters.formatDateTime(entry.changedAt)}',
                      style: const TextStyle(fontSize: 12),
                    ),
                    onTap: () {
                      showDialog<void>(
                        context: context,
                        builder: (_) => AuditDetailDialog(log: entry),
                      );
                    },
                  );
                },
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
