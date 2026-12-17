import 'package:flutter/material.dart';

import '../constants/app_constants.dart';
import '../models/category.dart';
import '../models/product.dart';

class ProductFormDialog extends StatefulWidget {
  final List<Category> categories;
  final Product? existingProduct;
  final int? initialCategoryId;

  const ProductFormDialog({
    super.key,
    required this.categories,
    this.existingProduct,
    this.initialCategoryId,
  });

  @override
  State<ProductFormDialog> createState() => _ProductFormDialogState();
}

class _ProductFormDialogState extends State<ProductFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _priceController;
  late final TextEditingController _stockController;
  int? _selectedCategoryId;

  bool get _isEditing => widget.existingProduct != null;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(
      text: widget.existingProduct?.name ?? '',
    );
    _priceController = TextEditingController(
      text: widget.existingProduct != null
          ? widget.existingProduct!.price.toStringAsFixed(2)
          : '',
    );
    _stockController = TextEditingController(
      text: widget.existingProduct?.stock.toString() ?? '1',
    );
    _selectedCategoryId = widget.existingProduct?.categoryId ??
        widget.initialCategoryId ??
        (widget.categories.isNotEmpty ? widget.categories.first.id : null);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _priceController.dispose();
    _stockController.dispose();
    super.dispose();
  }

  double? _parsePrice(String raw) {
    final normalized = raw.trim().replaceAll(',', '.');
    return double.tryParse(normalized);
  }

  void _submit() {
    if (!_formKey.currentState!.validate() || _selectedCategoryId == null) {
      return;
    }

    final price = _parsePrice(_priceController.text)!;
    final stock = int.parse(_stockController.text.trim());

    final product = Product(
      id: widget.existingProduct?.id,
      name: _nameController.text.trim(),
      price: double.parse(price.toStringAsFixed(2)),
      categoryId: _selectedCategoryId!,
      stock: stock,
      createdAt: widget.existingProduct?.createdAt ?? DateTime.now(),
    );

    Navigator.of(context).pop(product);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(_isEditing ? 'Редагувати продукт' : 'Новий продукт'),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _nameController,
                  autofocus: true,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Назва продукту *',
                    hintText: 'Наприклад: Ноутбук ProBook 15',
                    prefixIcon: Icon(Icons.inventory_2_outlined),
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Введіть назву продукту';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<int>(
                  initialValue: _selectedCategoryId,
                  decoration: const InputDecoration(
                    labelText: 'Категорія *',
                    prefixIcon: Icon(Icons.category_outlined),
                    border: OutlineInputBorder(),
                  ),
                  items: widget.categories
                      .where((c) => c.id != null)
                      .map(
                        (category) => DropdownMenuItem<int>(
                          value: category.id,
                          child: Text(category.name),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    setState(() => _selectedCategoryId = value);
                  },
                  validator: (value) =>
                      value == null ? 'Оберіть категорію' : null,
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _priceController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Ціна: ${AppConstants.currencySymbol} *',
                          hintText: '0.00',
                          prefixIcon: Icon(Icons.payments_outlined),
                          border: OutlineInputBorder(),
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Введіть ціну';
                          }
                          final parsed = _parsePrice(value);
                          if (parsed == null || parsed <= 0) {
                            return 'Ціна > 0';
                          }
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _stockController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Залишок *',
                          hintText: '0',
                          prefixIcon: Icon(Icons.warehouse_outlined),
                          border: OutlineInputBorder(),
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Введіть кількість';
                          }
                          final parsed = int.tryParse(value.trim());
                          if (parsed == null || parsed < 0) {
                            return 'Ціле число ≥ 0';
                          }
                          return null;
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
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
          child: Text(_isEditing ? 'Зберегти' : 'Додати'),
        ),
      ],
    );
  }
}