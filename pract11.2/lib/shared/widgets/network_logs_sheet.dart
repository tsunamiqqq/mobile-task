import 'package:flutter/material.dart';

import '../../core/constants/api_constants.dart';
import '../../core/network/interceptors/logging_interceptor.dart';
import '../models/network_log_entry.dart';

class NetworkLogsSheet extends StatelessWidget {
  final NetworkLogStore logStore;
  final VoidCallback onTestJwtRefresh;

  const NetworkLogsSheet({
    super.key,
    required this.logStore,
    required this.onTestJwtRefresh,
  });

  Color _tagColor(NetworkLogEntry entry) {
    if (entry.isError) return const Color(0xFFC62828);
    switch (entry.tag) {
      case 'AUTH':
        return const Color(0xFFEF6C00);
      case 'REFRESH':
        return const Color(0xFF00796B);
      case 'CACHE':
        return const Color(0xFF00838F);
      case 'COMPRESS':
        return const Color(0xFF2E7D32);
      case 'CANCEL':
        return const Color(0xFF546E7A);
      default:
        return ApiConstants.tealMid;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AnimatedBuilder(
      animation: logStore,
      builder: (context, _) {
        final entries = logStore.entries;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.outlineVariant,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    const Icon(
                      Icons.terminal_rounded,
                      color: ApiConstants.tealSeed,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Журнал Dio та Interceptors (${entries.length})',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: onTestJwtRefresh,
                      icon: const Icon(Icons.key_rounded, size: 18),
                      label: const Text('Тест 401'),
                    ),
                    IconButton(
                      tooltip: 'Очистити журнал',
                      onPressed: entries.isEmpty ? null : logStore.clear,
                      icon: const Icon(Icons.delete_sweep_outlined),
                    ),
                  ],
                ),
                const Divider(),
                Expanded(
                  child: entries.isEmpty
                      ? const Center(
                          child: Text('Мережевих подій ще немає'),
                        )
                      : ListView.separated(
                          itemCount: entries.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 8),
                          itemBuilder: (context, index) {
                            final entry = entries[index];
                            final color = _tagColor(entry);
                            return Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: theme.colorScheme.surfaceContainerLow,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: color.withValues(alpha: 0.25),
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 7,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: color.withValues(alpha: 0.14),
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                        child: Text(
                                          entry.tag,
                                          style: TextStyle(
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w700,
                                            color: color,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        '${entry.method} ${entry.path}',
                                        style: theme.textTheme.labelMedium
                                            ?.copyWith(
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      const Spacer(),
                                      if (entry.statusCode != null)
                                        Text(
                                          '${entry.statusCode}',
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w700,
                                            color: color,
                                          ),
                                        ),
                                      if (entry.durationMs != null) ...[
                                        const SizedBox(width: 6),
                                        Text(
                                          '${entry.durationMs} мс',
                                          style: theme.textTheme.bodySmall,
                                        ),
                                      ],
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          entry.detail,
                                          style: theme.textTheme.bodySmall,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        entry.formattedTime,
                                        style: theme.textTheme.labelSmall
                                            ?.copyWith(
                                          color: theme
                                              .colorScheme.onSurfaceVariant,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}