import 'package:flutter/material.dart';

import '../../core/constants/api_constants.dart';
import '../models/transfer_task.dart';

class TransferTaskCard extends StatelessWidget {
  final TransferTask task;
  final VoidCallback? onPause;
  final VoidCallback? onResume;
  final VoidCallback? onCancel;
  final VoidCallback? onRetry;
  final VoidCallback? onRemove;

  const TransferTaskCard({
    super.key,
    required this.task,
    this.onPause,
    this.onResume,
    this.onCancel,
    this.onRetry,
    this.onRemove,
  });

  Color _statusColor(BuildContext context) {
    switch (task.status) {
      case TransferStatus.completed:
        return const Color(0xFF00796B);
      case TransferStatus.inProgress:
      case TransferStatus.queued:
        return const Color(0xFF00838F);
      case TransferStatus.paused:
        return const Color(0xFFEF6C00);
      case TransferStatus.failed:
        return Theme.of(context).colorScheme.error;
      case TransferStatus.cancelled:
        return const Color(0xFF607D8B);
    }
  }

  String _statusLabel() {
    switch (task.status) {
      case TransferStatus.queued:
        return 'У черзі';
      case TransferStatus.inProgress:
        return task.direction == TransferDirection.upload
            ? 'Завантаження'
            : 'Встановлення';
      case TransferStatus.paused:
        return 'На паузі';
      case TransferStatus.completed:
        return 'Завершено';
      case TransferStatus.failed:
        return 'Помилка';
      case TransferStatus.cancelled:
        return 'Скасовано';
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = _statusColor(context);
    final isUpload = task.direction == TransferDirection.upload;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                SizedBox(
                  width: 48,
                  height: 48,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox(
                        width: 48,
                        height: 48,
                        child: CircularProgressIndicator(
                          value: task.status == TransferStatus.queued
                              ? null
                              : task.progress,
                          strokeWidth: 4.5,
                          backgroundColor: accent.withValues(alpha: 0.14),
                          valueColor: AlwaysStoppedAnimation<Color>(accent),
                        ),
                      ),
                      if (task.status == TransferStatus.completed)
                        Icon(Icons.check_rounded, color: accent, size: 22)
                      else if (task.status == TransferStatus.failed)
                        Icon(Icons.priority_high_rounded, color: accent, size: 22)
                      else if (task.status == TransferStatus.paused)
                        Icon(Icons.pause_rounded, color: accent, size: 22)
                      else if (task.status == TransferStatus.cancelled)
                        Icon(Icons.close_rounded, color: accent, size: 20)
                      else
                        Text(
                          task.percentLabel,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: accent,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        task.fileName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: accent.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              _statusLabel(),
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: accent,
                              ),
                            ),
                          ),
                          if (task.wasCompressed &&
                              task.compressionSavingsPercent > 0)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: ApiConstants.tealAccent
                                    .withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.compress_rounded,
                                    size: 13,
                                    color: ApiConstants.tealDeep,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    'Стиснуто -${task.compressionSavingsPercent}%',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: ApiConstants.tealDeep,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                if (task.isTerminal && onRemove != null)
                  IconButton(
                    tooltip: 'Прибрати зі списку',
                    onPressed: onRemove,
                    icon: const Icon(Icons.close_rounded, size: 20),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: task.status == TransferStatus.queued ? null : task.progress,
                minHeight: 7,
                backgroundColor: accent.withValues(alpha: 0.14),
                valueColor: AlwaysStoppedAnimation<Color>(accent),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  task.formattedProgressBytes,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                Text(
                  task.status == TransferStatus.inProgress
                      ? '${task.formattedSpeed} • ${task.percentLabel}'
                      : task.percentLabel,
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: accent,
                  ),
                ),
              ],
            ),
            if (task.errorMessage != null) ...[
              const SizedBox(height: 8),
              Text(
                task.errorMessage!,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.error,
                ),
              ),
            ],
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (!isUpload &&
                    task.status == TransferStatus.inProgress &&
                    onPause != null)
                  OutlinedButton.icon(
                    onPressed: onPause,
                    icon: const Icon(Icons.pause_rounded, size: 18),
                    label: const Text('Пауза'),
                  ),
                if (!isUpload &&
                    task.status == TransferStatus.paused &&
                    onResume != null)
                  FilledButton.icon(
                    onPressed: onResume,
                    icon: const Icon(Icons.play_arrow_rounded, size: 18),
                    label: const Text('Продовжити'),
                  ),
                if ((task.status == TransferStatus.inProgress ||
                        task.status == TransferStatus.queued ||
                        task.status == TransferStatus.paused) &&
                    onCancel != null)
                  TextButton.icon(
                    onPressed: onCancel,
                    icon: const Icon(Icons.cancel_outlined, size: 18),
                    label: const Text('Скасувати'),
                  ),
                if ((task.status == TransferStatus.failed ||
                        task.status == TransferStatus.cancelled) &&
                    onRetry != null)
                  FilledButton.tonalIcon(
                    onPressed: onRetry,
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: const Text('Повторити'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}