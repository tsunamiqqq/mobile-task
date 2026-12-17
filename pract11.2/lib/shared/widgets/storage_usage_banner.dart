import 'package:flutter/material.dart';

import '../../core/constants/api_constants.dart';
import '../models/file_item.dart';

class StorageUsageBanner extends StatelessWidget {
  final int usedBytes;
  final int quotaBytes;
  final int totalFiles;
  final int downloadedFiles;
  final bool fromCache;

  const StorageUsageBanner({
    super.key,
    required this.usedBytes,
    required this.quotaBytes,
    required this.totalFiles,
    required this.downloadedFiles,
    this.fromCache = false,
  });

  @override
  Widget build(BuildContext context) {
    final ratio = quotaBytes > 0 ? (usedBytes / quotaBytes).clamp(0.0, 1.0) : 0.0;
    final availableBytes = (quotaBytes - usedBytes).clamp(0, quotaBytes);
    final percentText = '${(ratio * 100).toStringAsFixed(1)}%';

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            ApiConstants.tealDeep,
            ApiConstants.tealSeed,
            ApiConstants.tealAccent,
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: ApiConstants.tealDeep.withValues(alpha: 0.22),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              SizedBox(
                width: 64,
                height: 64,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(
                      width: 64,
                      height: 64,
                      child: CircularProgressIndicator(
                        value: ratio < 0.02 && usedBytes > 0 ? 0.02 : ratio,
                        strokeWidth: 6,
                        backgroundColor: Colors.white.withValues(alpha: 0.22),
                        valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    ),
                    Text(
                      percentText,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Хмарне сховище',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            fromCache ? 'Із кешу' : 'Синхронізовано',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Використано ${FileItem.formatBytes(usedBytes)} з ${FileItem.formatBytes(quotaBytes)}',
                      style: const TextStyle(
                        color: Color(0xFFE0F2F1),
                        fontSize: 13.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Доступно: ${FileItem.formatBytes(availableBytes)}',
                      style: const TextStyle(
                        color: Color(0xFFB2DFDB),
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: ratio < 0.015 && usedBytes > 0 ? 0.015 : ratio,
              minHeight: 8,
              backgroundColor: Colors.white.withValues(alpha: 0.2),
              valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            children: [
              _StorageStatChip(
                icon: Icons.folder_copy_outlined,
                label: 'Файлів: $totalFiles',
              ),
              _StorageStatChip(
                icon: Icons.download_done_rounded,
                label: 'Скачано: $downloadedFiles',
              ),
              _StorageStatChip(
                icon: Icons.storage_rounded,
                label: 'Квота: ${FileItem.formatBytes(quotaBytes)}',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StorageStatChip extends StatelessWidget {
  final IconData icon;
  final String label;

  const _StorageStatChip({
    required this.icon,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: Colors.white),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}