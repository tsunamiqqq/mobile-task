import 'package:flutter/material.dart';

import '../constants/app_constants.dart';
import '../models/product.dart';
import '../utils/formatters.dart';

class ProductsTab extends StatelessWidget {
  final List<Product> products;
  final VoidCallback onAddProduct;
  final VoidCallback onSeedDemoData;
  final ValueChanged<Product> onEditProduct;
  final ValueChanged<Product> onDeleteProduct;
  final void Function(Product product, int delta) onAdjustStock;

  const ProductsTab({
    super.key,
    required this.products,
    required this.onAddProduct,
    required this.onSeedDemoData,
    required this.onEditProduct,
    required this.onDeleteProduct,
    required this.onAdjustStock,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    if (products.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.inventory_2_outlined,
                size: 72,
                color: colorScheme.outline,
              ),
              const SizedBox(height: 16),
              Text(
                'Товарів поки що немає',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              Text(
                'Додайте товари на склад або завантажте готовий набір демо-даних.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
              ),
              const SizedBox(height: 20),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                alignment: WrapAlignment.center,
                children: [
                  FilledButton.icon(
                    onPressed: onAddProduct,
                    icon: const Icon(Icons.add),
                    label: const Text('Додати товар'),
                  ),
                  OutlinedButton.icon(
                    onPressed: onSeedDemoData,
                    icon: const Icon(Icons.auto_awesome),
                    label: const Text('Заповнити демо-даними'),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 88),
      itemCount: products.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final product = products[index];
        final isLowStock = product.stock < AppConstants.defaultLowStockThreshold;

        return Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: colorScheme.outlineVariant),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            product.name,
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            Formatters.formatPrice(product.price),
                            style: Theme.of(context)
                                .textTheme
                                .titleSmall
                                ?.copyWith(
                                  color: colorScheme.primary,
                                  fontWeight: FontWeight.bold,
                                ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Редагувати',
                      icon: const Icon(Icons.edit_outlined),
                      onPressed: () => onEditProduct(product),
                    ),
                    IconButton(
                      tooltip: 'Видалити',
                      icon: Icon(
                        Icons.delete_outline,
                        color: colorScheme.error,
                      ),
                      onPressed: () => onDeleteProduct(product),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: isLowStock
                            ? colorScheme.errorContainer
                            : colorScheme.secondaryContainer,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        'Залишок: ${product.stock} шт.',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: isLowStock
                              ? colorScheme.onErrorContainer
                              : colorScheme.onSecondaryContainer,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.outlined(
                      visualDensity: VisualDensity.compact,
                      tooltip: 'Зменшити залишок',
                      icon: const Icon(Icons.remove, size: 16),
                      onPressed: product.stock > 0
                          ? () => onAdjustStock(product, -1)
                          : null,
                    ),
                    const SizedBox(width: 4),
                    IconButton.outlined(
                      visualDensity: VisualDensity.compact,
                      tooltip: 'Збільшити залишок',
                      icon: const Icon(Icons.add, size: 16),
                      onPressed: () => onAdjustStock(product, 1),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
