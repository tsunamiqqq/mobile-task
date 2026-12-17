import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/api_constants.dart';
import '../../../shared/models/file_item.dart';
import '../../../shared/widgets/file_preview_dialog.dart';
import '../../../shared/widgets/share_file_dialog.dart';
import '../../../shared/widgets/storage_usage_banner.dart';
import '../file_manager_provider.dart';

class FilesTab extends StatelessWidget {
  const FilesTab({super.key});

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

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');
    return '$day.$month.${date.year} $hour:$minute';
  }

  Future<void> _showRenameDialog(
    BuildContext context,
    FileManagerProvider provider,
    FileItem file,
  ) async {
    final controller = TextEditingController(text: file.name);
    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Text('Перейменувати файл'),
          content: TextField(
            controller: controller,
            autofocus: true,
            decoration: const InputDecoration(
              labelText: 'Нова назва файлу',
            ),
            onSubmitted: (value) => Navigator.of(dialogContext).pop(value),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Скасувати'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(controller.text),
              child: const Text('Зберегти'),
            ),
          ],
        );
      },
    );
    controller.dispose();

    if (result != null && result.trim().isNotEmpty && result.trim() != file.name) {
      await provider.renameFile(file.id, result.trim());
    }
  }

  Future<void> _confirmDelete(
    BuildContext context,
    FileManagerProvider provider,
    FileItem file,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Text('Видалити файл?'),
          content: Text(
            'Файл "${file.name}" (${file.formattedSize}) буде остаточно видалено з хмарного сховища.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Скасувати'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: Theme.of(dialogContext).colorScheme.error,
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Видалити'),
            ),
          ],
        );
      },
    );

    if (confirmed == true) {
      await provider.deleteFile(file.id);
    }
  }

  void _openPreview(
    BuildContext context,
    FileManagerProvider provider,
    FileItem file,
  ) {
    showDialog<void>(
      context: context,
      builder: (_) => FilePreviewDialog(
        file: file,
        previewBytes: provider.getPreviewBytes(file),
      ),
    );
  }

  Future<void> _openShare(
    BuildContext context,
    FileManagerProvider provider,
    FileItem file,
  ) async {
    final link = await provider.resolveShareLink(file);
    if (!context.mounted) return;
    showDialog<void>(
      context: context,
      builder: (_) => ShareFileDialog(
        file: file,
        shareLink: link,
        onOpenLink: () => provider.openShareLink(link),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<FileManagerProvider>();
    final theme = Theme.of(context);
    final files = provider.filteredFiles;

    return RefreshIndicator(
      onRefresh: () => provider.loadFiles(forceRefresh: true),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        children: [
          StorageUsageBanner(
            usedBytes: provider.usedBytes,
            quotaBytes: provider.quotaBytes,
            totalFiles: provider.files.length,
            downloadedFiles: provider.downloadedFilesCount,
            fromCache: provider.lastLoadFromCache,
          ),
          const SizedBox(height: 16),
          TextField(
            onChanged: provider.setSearchQuery,
            decoration: InputDecoration(
              hintText: 'Пошук файлів за назвою або типом...',
              prefixIcon: const Icon(Icons.search_rounded),
              filled: true,
              fillColor: theme.brightness == Brightness.dark
                  ? theme.colorScheme.surfaceContainerHigh
                  : Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _CategoryChip(
                  label: 'Усі',
                  selected: provider.selectedCategory == null,
                  onSelected: () => provider.setSelectedCategory(null),
                ),
                const SizedBox(width: 8),
                _CategoryChip(
                  label: 'Зображення',
                  selected: provider.selectedCategory == FileCategory.image,
                  onSelected: () =>
                      provider.setSelectedCategory(FileCategory.image),
                ),
                const SizedBox(width: 8),
                _CategoryChip(
                  label: 'PDF',
                  selected: provider.selectedCategory == FileCategory.pdf,
                  onSelected: () =>
                      provider.setSelectedCategory(FileCategory.pdf),
                ),
                const SizedBox(width: 8),
                _CategoryChip(
                  label: 'Документи',
                  selected: provider.selectedCategory == FileCategory.document,
                  onSelected: () =>
                      provider.setSelectedCategory(FileCategory.document),
                ),
                const SizedBox(width: 8),
                _CategoryChip(
                  label: 'Архіви',
                  selected: provider.selectedCategory == FileCategory.archive,
                  onSelected: () =>
                      provider.setSelectedCategory(FileCategory.archive),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          if (provider.isLoadingFiles && !provider.hasLoadedOnce)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 48),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (provider.filesError != null && provider.files.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    Icon(
                      Icons.cloud_off_rounded,
                      size: 44,
                      color: theme.colorScheme.error,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      provider.filesError!,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 14),
                    FilledButton.icon(
                      onPressed: () => provider.loadFiles(forceRefresh: true),
                      icon: const Icon(Icons.refresh_rounded),
                      label: const Text('Повторити запит'),
                    ),
                  ],
                ),
              ),
            )
          else if (files.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  children: [
                    Icon(
                      Icons.folder_open_rounded,
                      size: 46,
                      color: ApiConstants.tealSeed.withValues(alpha: 0.45),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Файлів за цим фільтром не знайдено',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            ...files.map(
              (file) => Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: ApiConstants.tealSeed
                                  .withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Icon(
                              _iconForCategory(file.category),
                              color: ApiConstants.tealDeep,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  file.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  '${file.categoryLabel} • ${file.formattedSize} • ${_formatDate(file.uploadedAt)}',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      if (file.isCompressed || file.isDownloaded) ...[
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            if (file.isDownloaded)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: ApiConstants.tealSeed
                                      .withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Text(
                                  'Збережено локально',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: ApiConstants.tealDeep,
                                  ),
                                ),
                              ),
                            if (file.isCompressed &&
                                file.compressionSavingsPercent > 0)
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
                                child: Text(
                                  'Стиснуто -${file.compressionSavingsPercent}%',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: ApiConstants.tealDeep,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          TextButton.icon(
                            onPressed: () =>
                                _openPreview(context, provider, file),
                            icon: const Icon(Icons.visibility_outlined, size: 18),
                            label: const Text('Перегляд'),
                          ),
                          TextButton.icon(
                            onPressed: () =>
                                _openShare(context, provider, file),
                            icon: const Icon(Icons.share_outlined, size: 18),
                            label: const Text('Поділитися'),
                          ),
                          TextButton.icon(
                            onPressed: () =>
                                _showRenameDialog(context, provider, file),
                            icon: const Icon(Icons.edit_outlined, size: 18),
                            label: const Text('Перейменувати'),
                          ),
                          TextButton.icon(
                            style: TextButton.styleFrom(
                              foregroundColor: theme.colorScheme.error,
                            ),
                            onPressed: () =>
                                _confirmDelete(context, provider, file),
                            icon: const Icon(Icons.delete_outline_rounded, size: 18),
                            label: const Text('Видалити'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onSelected;

  const _CategoryChip({
    required this.label,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onSelected(),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    );
  }
}