import 'package:flutter/material.dart';

import '../constants/app_constants.dart';
import '../models/audit_log.dart';
import '../widgets/summary_metric_card.dart';

class AuditStatsTab extends StatelessWidget {
  final AuditStats stats;
  final List<TriggerInfo> triggers;

  const AuditStatsTab({
    super.key,
    required this.stats,
    required this.triggers,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final maxTableCount = stats.byTable.values.fold<int>(
      0,
      (maxVal, val) => val > maxVal ? val : maxVal,
    );

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      children: [
        SummaryMetricCard(
          icon: Icons.fact_check_outlined,
          label: 'Всього подій у журналі аудиту',
          value: '${stats.totalLogs}',
          accentColor: colorScheme.primary,
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: SummaryMetricCard(
                icon: Icons.add_circle_outline,
                label: 'INSERT',
                value: '${stats.insertCount}',
                accentColor: Colors.green,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: SummaryMetricCard(
                icon: Icons.edit_outlined,
                label: 'UPDATE',
                value: '${stats.updateCount}',
                accentColor: Colors.blue,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: SummaryMetricCard(
                icon: Icons.delete_outline,
                label: 'DELETE',
                value: '${stats.deleteCount}',
                accentColor: colorScheme.error,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: SummaryMetricCard(
                icon: Icons.bolt_outlined,
                label: 'Активних тригерів',
                value: '${triggers.length}',
                accentColor: Colors.deepPurple,
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        Text(
          'Події по таблицях',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        const SizedBox(height: 8),
        if (stats.byTable.isEmpty)
          _emptyBox(context, 'Немає записаних подій.')
        else
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: colorScheme.outlineVariant),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: stats.byTable.entries.map((entry) {
                  final ratio =
                      maxTableCount == 0 ? 0.0 : entry.value / maxTableCount;
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              AppConstants.tableLabel(entry.key),
                              style:
                                  const TextStyle(fontWeight: FontWeight.w500),
                            ),
                            Text(
                              '${entry.value}',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: colorScheme.primary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: LinearProgressIndicator(
                            value: ratio,
                            minHeight: 8,
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
        if (stats.byActor.isNotEmpty) ...[
          const SizedBox(height: 20),
          Text(
            'Активність операторів',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: stats.byActor.entries
                .map(
                  (entry) => Chip(
                    avatar: const Icon(Icons.person_outline, size: 18),
                    label: Text('${entry.key}: ${entry.value}'),
                  ),
                )
                .toList(),
          ),
        ],
        const SizedBox(height: 20),
        Text(
          'Активні тригери SQLite',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        const SizedBox(height: 8),
        if (triggers.isEmpty)
          _emptyBox(context, 'Тригерів не знайдено.')
        else
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: colorScheme.outlineVariant),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                for (var i = 0; i < triggers.length; i++) ...[
                  ExpansionTile(
                    leading: Icon(
                      Icons.bolt_outlined,
                      color: colorScheme.primary,
                    ),
                    title: Text(
                      triggers[i].name,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text('Таблиця: ${triggers[i].tableName}'),
                    childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                    children: [
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: colorScheme.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: SelectableText(
                          triggers[i].sql,
                          style: const TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 11,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (i < triggers.length - 1) const Divider(height: 1),
                ],
              ],
            ),
          ),
      ],
    );
  }

  Widget _emptyBox(BuildContext context, String text) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(
        text,
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
      ),
    );
  }
}