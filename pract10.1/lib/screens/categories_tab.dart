import 'package:flutter/material.dart';

import '../models/category.dart';

class CategoriesTab extends StatelessWidget {
  final List<CategoryWithCount> categoriesWithCount;
  final VoidCallback onAddCategory;
  final VoidCallback onSeedDemoData;
  final ValueChanged<Category> onOpenCategory;
  final ValueChanged<Category> onEditCategory;
  final ValueChanged<CategoryWithCount> onBulkUpdatePrices;
  final ValueChanged<CategoryWithCount> onDeleteCategory;

  const CategoriesTab({
    super.key,
    required this.categoriesWithCount,
    required this.onAddCategory,
    required this.onSeedDemoData,
    required this.onOpenCategory,
    required this.onEditCategory,
    required this.onBulkUpdatePrices,
    required this.onDeleteCategory,
  });

  String _pluralizeProducts(int count) {
    final mod100 = count % 100;
    final mod10 = count % 10;
    if (mod100 >= 11 && mod100 <= 14) return '$count продуктів';
    if (mod10 == 1) return '$count продукт';
    if (mod10 >= 2 && mod10 <= 4) return '$count продукти';
    return '$count продуктів';
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    if (categoriesWithCount.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.category_outlined,
                size: 72,
                color: colorScheme.outline,
              ),
              const SizedBox(height: 16),
              Text(
                'Категорій поки що немає',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              Text(
                'Створіть першу категорію або завантажте готовий набір демо-даних для швидкого тестування JOIN-запитів.',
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
                    onPressed: onAddCategory,
                    icon: const Icon(Icons.add),
                    label: const Text('Створити категорію'),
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
      itemCount: categoriesWithCount.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final item = categoriesWithCount[index];
        final category = item.category;

        return Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: colorScheme.outlineVariant),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => onOpenCategory(category),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.folder_outlined,
                      color: colorScheme.onPrimaryContainer,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                category.name,
                                style: Theme.of(context)
                                    .textTheme
                                    .titleMedium
                                    ?.copyWith(fontWeight: FontWeight.w600),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: colorScheme.secondaryContainer,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                _pluralizeProducts(item.productCount),
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: colorScheme.onSecondaryContainer,
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (category.description.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text(
                            category.description,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  PopupMenuButton<String>(
                    tooltip: 'Дії з категорією',
                    onSelected: (value) {
                      switch (value) {
                        case 'edit':
                          onEditCategory(category);
                          break;
                        case 'prices':
                          onBulkUpdatePrices(item);
                          break;
                        case 'delete':
                          onDeleteCategory(item);
                          break;
                      }
                    },
                    itemBuilder: (_) => [
                      const PopupMenuItem(
                        value: 'edit',
                        child: ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(Icons.edit_outlined),
                          title: Text('Редагувати'),
                        ),
                      ),
                      const PopupMenuItem(
                        value: 'prices',
                        child: ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(Icons.price_change_outlined),
                          title: Text('Оновити ціни'),
                        ),
                      ),
                      PopupMenuItem(
                        value: 'delete',
                        child: ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(
                            Icons.delete_outline,
                            color: colorScheme.error,
                          ),
                          title: Text(
                            'Видалити',
                            style: TextStyle(color: colorScheme.error),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}