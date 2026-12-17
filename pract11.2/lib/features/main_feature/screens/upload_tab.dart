import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/api_constants.dart';
import '../../../shared/widgets/transfer_task_card.dart';
import '../file_manager_provider.dart';

class UploadTab extends StatelessWidget {
  const UploadTab({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<FileManagerProvider>();
    final theme = Theme.of(context);
    final queue = provider.uploadQueue;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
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
                        Icons.cloud_upload_rounded,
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
                            'Завантаження файлів у хмару',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Підтримка черги, стиснення зображень, скасування та повтору',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: provider.pickAndEnqueueFiles,
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: const Icon(Icons.attach_file_rounded),
                  label: const Text(
                    'Обрати файли з пристрою',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Швидкий тест завантаження:',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: provider.enqueueSampleImage,
                      icon: const Icon(Icons.image_outlined, size: 18),
                      label: const Text('+ Фото'),
                    ),
                    OutlinedButton.icon(
                      onPressed: provider.enqueueSamplePdf,
                      icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
                      label: const Text('+ PDF звіт'),
                    ),
                    OutlinedButton.icon(
                      onPressed: provider.enqueueSampleText,
                      icon: const Icon(Icons.description_outlined, size: 18),
                      label: const Text('+ Текст'),
                    ),
                  ],
                ),
                const Divider(height: 24),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  value: provider.autoCompressImages,
                  onChanged: provider.setAutoCompressImages,
                  title: const Text(
                    'Стиснення зображень перед відправкою',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                  subtitle: const Text(
                    'CompressionInterceptor зменшує розмір PNG/JPG на ~38%',
                    style: TextStyle(fontSize: 12.5),
                  ),
                ),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  value: provider.simulateNextUploadError,
                  onChanged: provider.setSimulateNextUploadError,
                  title: const Text(
                    'Імітувати помилку сервера 503',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                  subtitle: const Text(
                    'Для демонстрації кнопки "Повторити" при збої передачі',
                    style: TextStyle(fontSize: 12.5),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            Expanded(
              child: Text(
                'Черга завантажень (${queue.length})',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            if (queue.any((t) => t.isTerminal))
              TextButton.icon(
                onPressed: provider.clearFinishedUploads,
                icon: const Icon(Icons.cleaning_services_outlined, size: 18),
                label: const Text('Очистити завершені'),
              ),
          ],
        ),
        const SizedBox(height: 10),
        if (queue.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 32),
              child: Column(
                children: [
                  Icon(
                    Icons.cloud_done_outlined,
                    size: 46,
                    color: ApiConstants.tealSeed.withValues(alpha: 0.45),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Черга завантажень порожня',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Оберіть файли з пристрою або додайте тестові файли вище',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          )
        else
          ...queue.map(
            (task) => TransferTaskCard(
              task: task,
              onCancel: () => provider.cancelUpload(task.id),
              onRetry: () => provider.retryUpload(task.id),
              onRemove: () => provider.removeUploadTask(task.id),
            ),
          ),
      ],
    );
  }
}