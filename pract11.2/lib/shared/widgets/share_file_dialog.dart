import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/constants/api_constants.dart';
import '../models/file_item.dart';

class ShareFileDialog extends StatelessWidget {
  final FileItem file;
  final String shareLink;
  final VoidCallback? onOpenLink;

  const ShareFileDialog({
    super.key,
    required this.file,
    required this.shareLink,
    this.onOpenLink,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final effectiveLink = shareLink.isNotEmpty
        ? shareLink
        : (file.downloadUrl.isNotEmpty
            ? file.downloadUrl
            : '${ApiConstants.baseUrl}${ApiConstants.downloadEndpoint}/${file.id}');

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: const Row(
        children: [
          Icon(Icons.share_rounded, color: ApiConstants.tealSeed),
          SizedBox(width: 10),
          Expanded(child: Text('Поділитися файлом')),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            file.name,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${file.categoryLabel} • ${file.formattedSize}',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: theme.colorScheme.outlineVariant),
            ),
            child: SelectableText(
              effectiveLink,
              style: theme.textTheme.bodySmall?.copyWith(
                fontFamily: 'monospace',
              ),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Закрити'),
        ),
        if (onOpenLink != null)
          OutlinedButton.icon(
            onPressed: onOpenLink,
            icon: const Icon(Icons.open_in_new_rounded, size: 18),
            label: const Text('Відкрити'),
          ),
        FilledButton.icon(
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: effectiveLink));
            if (context.mounted) {
              Navigator.of(context).pop();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Посилання на файл скопійовано у буфер обміну'),
                ),
              );
            }
          },
          icon: const Icon(Icons.copy_rounded, size: 18),
          label: const Text('Копіювати посилання'),
        ),
      ],
    );
  }
}