import 'package:flutter/material.dart';

import '../constants/app_constants.dart';

class PriceUpdateDialog extends StatefulWidget {
  final String categoryName;

  const PriceUpdateDialog({super.key, required this.categoryName});

  @override
  State<PriceUpdateDialog> createState() => _PriceUpdateDialogState();
}

class _PriceUpdateDialogState extends State<PriceUpdateDialog> {
  final _formKey = GlobalKey<FormState>();
  final _multiplierController = TextEditingController(text: '1.10');

  @override
  void dispose() {
    _multiplierController.dispose();
    super.dispose();
  }

  double? _parseMultiplier(String raw) {
    return double.tryParse(raw.trim().replaceAll(',', '.'));
  }

  void _selectPreset(double value) {
    setState(() {
      _multiplierController.text = value.toStringAsFixed(2);
    });
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final multiplier = _parseMultiplier(_multiplierController.text)!;
    Navigator.of(context).pop(multiplier);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Оновити ціни в категорії'),
      content: SizedBox(
        width: 400,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Категорія: "${widget.categoryName}"',
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: 8),
              Text(
                'Оберіть готовий відсоток або вкажіть коефіцієнт множення.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: AppConstants.priceMultiplierPresets.entries.map((e) {
                  return ActionChip(
                    label: Text(e.key),
                    onPressed: () => _selectPreset(e.value),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _multiplierController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Коефіцієнт ціни',
                  prefixIcon: Icon(Icons.percent),
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Введіть коефіцієнт';
                  }
                  final parsed = _parseMultiplier(value);
                  if (parsed == null || parsed <= 0) {
                    return 'Має бути числом > 0';
                  }
                  return null;
                },
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Скасувати'),
        ),
        FilledButton(
          onPressed: _submit,
          child: const Text('Застосувати'),
        ),
      ],
    );
  }
}