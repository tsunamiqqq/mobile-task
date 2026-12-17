import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/api_constants.dart';
import '../../../shared/models/file_item.dart';
import '../../../shared/models/transfer_task.dart';
import '../../../shared/widgets/transfer_task_card.dart';
import '../file_manager_provider.dart';

class DownloadTab extends StatelessWidget {
  const DownloadTab({super.key});

  IconData _iconForCategory(FileCategory category) {
    switch (category) {
      case FileCategory.image:
        return Icons.image_rounded;
      case FileCategory.pdf:
        return Icons.picture_as_pdf_rounded;
      case FileCategory.document:
        return Icons.description_rounded;
      case FileCategory.archive:
        return Icons.folder_zip_rounded;
      case FileCategory.other:
        return Icons.insert_drive_file_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<FileManagerProvider>();
    final theme = Theme.of(context);
    final queue = provider.downloadQueue;
    final files = provider.files;

    return RefreshIndicator(
      onRefresh: () => provider.loadFiles(forceRefresh: true),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: ApiConstants.tealSeed.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(
                          Icons.cloud_download_rounded,
                          color: ApiConstants.tealSeed,
                          size: 26,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Менеджер встановлення',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Пауза та відновлення з точного байта',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    children: [
                      FilledButton.icon(
                        onPressed:
                            files.isEmpty ? null : provider.downloadAllPending,
                        icon: const Icon(Icons.download_for_offline_outlined),
                        label: const Text('Скачати всі файли'),
                      ),
                      if (queue.any((t) => t.isTerminal))
                        OutlinedButton.icon(
                          onPressed: provider.clearFinishedDownloads,
                          icon: const Icon(Icons.cleaning_services_outlined),
                          label: const Text('Очистити завершені'),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          if (queue.isNotEmpty) ...[
            const SizedBox(height: 18),
            Text(
              'Черга скачувань (${queue.length})',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 10),
            ...queue.map(
              (task) => TransferTaskCard(
                task: task,
                onPause: () => provider.pauseDownload(task.id),
                onResume: () => provider.resumeDownload(task.id),
                onCancel: () => provider.cancelDownload(task.id),
                onRetry: () {
                  final file = files
                      .where((f) => f.id == task.fileId)
                      .firstOrNull;
                  if (file != null) {
                    provider.startDownload(file);
                  }
                },
                onRemove: () => provider.removeDownloadTask(task.id),
              ),
            ),
          ],
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Файли на сервері (${files.length})',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (provider.isLoadingFiles)
                const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
            ],
          ),
          const SizedBox(height: 10),
          if (provider.filesError != null && files.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    Icon(
                      Icons.wifi_off_rounded,
                      size: 40,
                      color: theme.colorScheme.error,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      provider.filesError!,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: () => provider.loadFiles(forceRefresh: true),
                      icon: const Icon(Icons.refresh_rounded),
                      label: const Text('Повторити'),
                    ),
                  ],
                ),
              ),
            )
          else if (files.isEmpty && !provider.isLoadingFiles)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Center(
                  child: Text(
                    'На сервері ще немає файлів для встановлення',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
            )
          else
            ...files.map((file) {
              final activeTask = queue
                  .where(
                    (t) =>
                        t.fileId == file.id &&
                        (t.status == TransferStatus.inProgress ||
                            t.status == TransferStatus.paused ||
                            t.status == TransferStatus.queued),
                  )
                  .firstOrNull;

              return Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  leading: CircleAvatar(
                    backgroundColor:
                        ApiConstants.tealSeed.withValues(alpha: 0.12),
                    foregroundColor: ApiConstants.tealDeep,
                    child: Icon(_iconForCategory(file.category)),
                  ),
                  title: Text(
                    file.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Wrap(
                      spacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text('${file.categoryLabel} • ${file.formattedSize}'),
                        if (file.isDownloaded)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: ApiConstants.tealSeed
                                  .withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Text(
                              'Скачано',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: ApiConstants.tealDeep,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  trailing: activeTask != null
                      ? SizedBox(
                          width: 36,
                          height: 36,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              CircularProgressIndicator(
                                value: activeTask.progress,
                                strokeWidth: 3,
                              ),
                              Text(
                                '${(activeTask.progress * 100).round()}',
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        )
                      : FilledButton.tonalIcon(
                          onPressed: () => provider.startDownload(file),
                          icon: Icon(
                            file.isDownloaded
                                ? Icons.download_done_rounded
                                : Icons.download_rounded,
                            size: 18,
                          ),
                          label: Text(file.isDownloaded ? 'Ще раз' : 'Скачати'),
                        ),
                ),
              );
            }),
        ],
      ),
    );
  }
}