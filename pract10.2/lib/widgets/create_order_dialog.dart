import 'package:flutter/material.dart';

import '../constants/app_constants.dart';
import '../models/order_item.dart';
import '../models/product.dart';
import '../utils/formatters.dart';

class CreateOrderResult {
  final int userId;
  final List<OrderItemRequest> items;

  const CreateOrderResult({
    required this.userId,
    required this.items,
  });
}

class _DraftOrderLine {
  int productId;
  final TextEditingController qtyController;

  _DraftOrderLine({required this.productId, int initialQty = 1})
      : qtyController = TextEditingController(text: initialQty.toString());

  int get quantity => int.tryParse(qtyController.text.trim()) ?? 0;

  void dispose() {
    qtyController.dispose();
  }
}

class CreateOrderDialog extends StatefulWidget {
  final List<Product> products;

  const CreateOrderDialog({super.key, required this.products});

  @override
  State<CreateOrderDialog> createState() => _CreateOrderDialogState();
}

class _CreateOrderDialogState extends State<CreateOrderDialog> {
  final _formKey = GlobalKey<FormState>();
  int _selectedUserId = AppConstants.defaultUserId;
  late final List<_DraftOrderLine> _lines;

  @override
  void initState() {
    super.initState();
    _lines = [
      if (widget.products.isNotEmpty)
        _DraftOrderLine(productId: widget.products.first.id!),
    ];
  }

  @override
  void dispose() {
    for (final line in _lines) {
      line.dispose();
    }
    super.dispose();
  }

  Product _findProduct(int id) {
    return widget.products.firstWhere((p) => p.id == id);
  }

  double get _estimatedTotal {
    double total = 0.0;
    for (final line in _lines) {
      final qty = line.quantity;
      if (qty > 0) {
        total += _findProduct(line.productId).price * qty;
      }
    }
    return total;
  }

  bool get _hasStockWarning {
    final totals = <int, int>{};
    for (final line in _lines) {
      if (line.quantity > 0) {
        totals[line.productId] = (totals[line.productId] ?? 0) + line.quantity;
      }
    }
    for (final entry in totals.entries) {
      if (_findProduct(entry.key).stock < entry.value) {
        return true;
      }
    }
    return false;
  }

  void _addLine() {
    if (widget.products.isEmpty) return;
    final usedIds = _lines.map((l) => l.productId).toSet();
    final nextProduct = widget.products.firstWhere(
      (p) => !usedIds.contains(p.id),
      orElse: () => widget.products.first,
    );
    setState(() {
      _lines.add(_DraftOrderLine(productId: nextProduct.id!));
    });
  }

  void _removeLine(int index) {
    if (_lines.length <= 1) return;
    setState(() {
      _lines[index].dispose();
      _lines.removeAt(index);
    });
  }

  void _submit() {
    if (!_formKey.currentState!.validate() || _lines.isEmpty) return;

    final requests = _lines
        .map(
          (line) => OrderItemRequest(
            productId: line.productId,
            quantity: int.parse(line.qtyController.text.trim()),
          ),
        )
        .toList();

    Navigator.of(context).pop(
      CreateOrderResult(userId: _selectedUserId, items: requests),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return AlertDialog(
      title: const Text('Нове замовлення'),
      content: SizedBox(
        width: 480,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DropdownButtonFormField<int>(
                  initialValue: _selectedUserId,
                  decoration: const InputDecoration(
                    labelText: 'Користувач',
                    prefixIcon: Icon(Icons.person_outline),
                    border: OutlineInputBorder(),
                  ),
                  items: AppConstants.availableUserIds
                      .map(
                        (id) => DropdownMenuItem<int>(
                          value: id,
                          child: Text('Користувач #$id'),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => _selectedUserId = value);
                    }
                  },
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Позиції замовлення',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                    TextButton.icon(
                      onPressed: _addLine,
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text('Додати позицію'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                for (var i = 0; i < _lines.length; i++) ...[
                  _buildLineRow(context, i),
                  const SizedBox(height: 10),
                ],
                if (_hasStockWarning)
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: colorScheme.errorContainer,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      'Запитана кількість перевищує залишок на складі. При оформленні спрацює відкат транзакції.',
                      style: TextStyle(
                        fontSize: 12,
                        color: colorScheme.onErrorContainer,
                      ),
                    ),
                  ),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: colorScheme.primaryContainer.withValues(alpha: 0.45),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Сума замовлення:',
                        style: TextStyle(fontWeight: FontWeight.w500),
                      ),
                      Text(
                        Formatters.formatPrice(_estimatedTotal),
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: colorScheme.primary,
                            ),
                      ),
                    ],
                  ),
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
          child: const Text('Оформити'),
        ),
      ],
    );
  }

  Widget _buildLineRow(BuildContext context, int index) {
    final line = _lines[index];
    final product = _findProduct(line.productId);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 3,
          child: DropdownButtonFormField<int>(
            initialValue: line.productId,
            isExpanded: true,
            decoration: InputDecoration(
              labelText: 'Товар',
              helperText:
                  '${Formatters.formatPrice(product.price)}. Залишок: ${product.stock} шт.',
              border: const OutlineInputBorder(),
              isDense: true,
            ),
            items: widget.products
                .where((p) => p.id != null)
                .map(
                  (p) => DropdownMenuItem<int>(
                    value: p.id,
                    child: Text(
                      p.name,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                )
                .toList(),
            onChanged: (value) {
              if (value != null) {
                setState(() => line.productId = value);
              }
            },
          ),
        ),
        const SizedBox(width: 8),
        SizedBox(
          width: 84,
          child: TextFormField(
            controller: line.qtyController,
            keyboardType: TextInputType.number,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Кількість',
              border: OutlineInputBorder(),
              isDense: true,
            ),
            validator: (value) {
              final parsed = int.tryParse((value ?? '').trim());
              if (parsed == null || parsed <= 0) {
                return '> 0';
              }
              return null;
            },
          ),
        ),
        if (_lines.length > 1)
          IconButton(
            tooltip: 'Прибрати позицію',
            icon: Icon(
              Icons.remove_circle_outline,
              color: Theme.of(context).colorScheme.error,
            ),
            onPressed: () => _removeLine(index),
          ),
      ],
    );
  }
}
