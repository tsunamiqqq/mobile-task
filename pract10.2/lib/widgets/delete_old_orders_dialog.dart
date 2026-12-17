import 'package:flutter/material.dart';

class DeleteOldOrdersDialog extends StatefulWidget {
  const DeleteOldOrdersDialog({super.key});

  @override
  State<DeleteOldOrdersDialog> createState() => _DeleteOldOrdersDialogState();
}

class _DeleteOldOrdersDialogState extends State<DeleteOldOrdersDialog> {
  int _selectedDays = 30;

  DateTime _computeCutoff() {
    if (_selectedDays == 0) {
      return DateTime.now().add(const Duration(seconds: 1));
    }
    return DateTime.now().subtract(Duration(days: _selectedDays));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Видалити старі замовлення'),
      content: SizedBox(
        width: 400,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Будуть видалені лише завершені замовлення за обраний період разом із повʼязаними позиціями.',
            ),
            const SizedBox(height: 16),
            RadioGroup<int>(
              groupValue: _selectedDays,
              onChanged: (value) {
                if (value != null) {
                  setState(() => _selectedDays = value);
                }
              },
              child: const Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  RadioListTile<int>(
                    contentPadding: EdgeInsets.zero,
                    value: 30,
                    title: Text('Старші за 30 днів'),
                  ),
                  RadioListTile<int>(
                    contentPadding: EdgeInsets.zero,
                    value: 7,
                    title: Text('Старші за 7 днів'),
                  ),
                  RadioListTile<int>(
                    contentPadding: EdgeInsets.zero,
                    value: 0,
                    title: Text('Усі завершені замовлення'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Скасувати'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: Theme.of(context).colorScheme.error,
            foregroundColor: Theme.of(context).colorScheme.onError,
          ),
          onPressed: () => Navigator.of(context).pop(_computeCutoff()),
          child: const Text('Видалити'),
        ),
      ],
    );
  }
}
