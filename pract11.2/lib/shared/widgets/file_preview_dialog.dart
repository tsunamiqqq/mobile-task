import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../core/constants/api_constants.dart';
import '../models/file_item.dart';

class FilePreviewDialog extends StatelessWidget {
  final FileItem file;
  final Uint8List? previewBytes;

  const FilePreviewDialog({
    super.key,
    required this.file,
    required this.previewBytes,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520, maxHeight: 620),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    backgroundColor:
                        ApiConstants.tealSeed.withValues(alpha: 0.14),
                    foregroundColor: ApiConstants.tealDeep,
                    child: Icon(_iconForCategory(file.category)),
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
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          '${file.categoryLabel} • ${file.formattedSize} • ${file.mimeType}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Flexible(
                child: SingleChildScrollView(
                  child: _buildPreviewContent(context),
                ),
              ),
              const SizedBox(height: 16),
              if (file.isCompressed && file.originalSizeBytes != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: ApiConstants.tealAccent.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      'Оптимізовано CompressionInterceptor: ${FileItem.formatBytes(file.originalSizeBytes!)} > ${file.formattedSize} (-${file.compressionSavingsPercent}%)',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: ApiConstants.tealDeep,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Закрити'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPreviewContent(BuildContext context) {
    final theme = Theme.of(context);

    if (file.category == FileCategory.image &&
        previewBytes != null &&
        previewBytes!.isNotEmpty) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Container(
          color: const Color(0xFFE0F2F1),
          child: Image.memory(
            previewBytes!,
            fit: BoxFit.contain,
            height: 260,
            errorBuilder: (context, error, stackTrace) {
              return _fallbackPreviewBox(theme);
            },
          ),
        ),
      );
    }

    if (file.category == FileCategory.pdf) {
      return Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: theme.colorScheme.outlineVariant),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.picture_as_pdf_rounded,
                  color: Color(0xFFC62828),
                  size: 28,
                ),
                const SizedBox(width: 10),
                Text(
                  'Попередній перегляд PDF',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const Divider(height: 22),
            Text(
              file.contentPreview ?? 'PDF-документ готовий до перегляду.',
              style: theme.textTheme.bodyMedium?.copyWith(height: 1.5),
            ),
          ],
        ),
      );
    }

    if (file.category == FileCategory.document) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: theme.colorScheme.outlineVariant),
        ),
        child: SelectableText(
          file.contentPreview ?? 'Текстовий файл порожній.',
          style: theme.textTheme.bodyMedium?.copyWith(
            fontFamily: 'monospace',
            height: 1.45,
          ),
        ),
      );
    }

    return _fallbackPreviewBox(theme);
  }

  Widget _fallbackPreviewBox(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Icon(
            _iconForCategory(file.category),
            size: 52,
            color: ApiConstants.tealSeed,
          ),
          const SizedBox(height: 12),
          Text(
            file.contentPreview ?? 'Попередній перегляд недоступний для цього формату.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium,
          ),
        ],
      ),
    );
  }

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
}