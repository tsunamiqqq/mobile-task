import 'package:flutter/material.dart';

class OfflineBanner extends StatelessWidget {
  final bool isOffline;
  final bool isSimulated;
  final bool isFromCache;
  final DateTime? cachedAt;
  final VoidCallback? onAction;

  const OfflineBanner({
    super.key,
    required this.isOffline,
    required this.isSimulated,
    required this.isFromCache,
    this.cachedAt,
    this.onAction,
  });

  String _formatTime(DateTime time) {
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  @override
  Widget build(BuildContext context) {
    if (!isOffline && !isFromCache) {
      return const SizedBox.shrink();
    }

    final timeSuffix =
        cachedAt != null ? ' (оновлено о ${_formatTime(cachedAt!)})' : '';
    final String text;
    if (isSimulated) {
      text = 'Офлайн-режим: показано дані з локального кешу Hive$timeSuffix';
    } else if (isOffline) {
      text = 'Немає інтернету: працюємо з локальним кешем Hive$timeSuffix';
    } else {
      text = 'Показано збережені дані з кешу Hive$timeSuffix';
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFFFF1E6), Color(0xFFFFE4E6)],
        ),
        border: Border(
          bottom: BorderSide(
            color: const Color(0xFFE11D48).withValues(alpha: 0.22),
          ),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: const Color(0xFFE11D48).withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(
              isOffline ? Icons.cloud_off_rounded : Icons.storage_rounded,
              size: 16,
              color: const Color(0xFFBE123C),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: Color(0xFF881337),
              ),
            ),
          ),
          if (onAction != null) ...[
            const SizedBox(width: 8),
            TextButton(
              onPressed: onAction,
              style: TextButton.styleFrom(
                foregroundColor: const Color(0xFFBE123C),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                isSimulated ? 'Увімкнути мережу' : 'Оновити',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}