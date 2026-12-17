import 'package:flutter/material.dart';

import '../constants/app_constants.dart';
import '../models/category.dart';
import '../models/product.dart';
import '../utils/formatters.dart';
import '../widgets/summary_metric_card.dart';

class StatisticsTab extends StatelessWidget {
  final double totalStockValue;
  final int totalProductsCount;
  final List<CategoryWithCount> categoriesWithCount;
  final List<CategoryMaxPrice> mostExpensiveByCategory;
  final List<ProductWithCategory> lowStockProducts;
  final int lowStockThreshold;
  final ValueChanged<int> onLowStockThresholdChanged;

  const StatisticsTab({
    super.key,
    required this.totalStockValue,
    required this.totalProductsCount,
    required this.categoriesWithCount,
    required this.mostExpensiveByCategory,
    required this.lowStockProducts,
    required this.lowStockThreshold,
    required this.onLowStockThresholdChanged,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final maxCategoryCount = categoriesWithCount.fold<int>(
      0,
      (maxVal, item) => item.productCount > maxVal ? item.productCount : maxVal,
    );

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      children: [
        SummaryMetricCard(
          icon: Icons.account_balance_wallet_outlined,
          label: 'Загальна вартість товарів на складі',
          value: Formatters.formatPrice(totalStockValue),
          accentColor: colorScheme.primary,
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: SummaryMetricCard(
                icon: Icons.category_outlined,
                label: 'Категорій',
                value: '${categoriesWithCount.length}',
                accentColor: Colors.teal,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: SummaryMetricCard(
                icon: Icons.inventory_2_outlined,
                label: 'Продуктів',
                value: '$totalProductsCount',
                accentColor: Colors.deepOrange,
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),

        _SectionHeader(
          icon: Icons.workspace_premium_outlined,
          title: 'Найдорожчий продукт у категорії',
          subtitle: 'INNER JOIN + GROUP BY + MAX(price)',
        ),
        const SizedBox(height: 8),
        if (mostExpensiveByCategory.isEmpty)
          const _EmptySectionNote(
            text: 'Додайте категорії та продукти для формування рейтингу.',
          )
        else
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: colorScheme.outlineVariant),
            ),
            child: Column(
              children: [
                for (var i = 0; i < mostExpensiveByCategory.length; i++) ...[
                  ListTile(
                    leading: CircleAvatar(
                      backgroundColor: colorScheme.primaryContainer,
                      foregroundColor: colorScheme.onPrimaryContainer,
                      child: Text('${i + 1}'),
                    ),
                    title: Text(
                      mostExpensiveByCategory[i].productName,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(mostExpensiveByCategory[i].categoryName),
                    trailing: Text(
                      Formatters.formatPrice(
                        mostExpensiveByCategory[i].maxPrice,
                      ),
                      style: TextStyle(
                        color: colorScheme.primary,
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                  ),
                  if (i < mostExpensiveByCategory.length - 1)
                    const Divider(height: 1),
                ],
              ],
            ),
          ),

        const SizedBox(height: 20),

        _SectionHeader(
          icon: Icons.bar_chart_outlined,
          title: 'Кількість продуктів по категоріях',
          subtitle: 'LEFT JOIN + COUNT(p.id) + GROUP BY',
        ),
        const SizedBox(height: 8),
        if (categoriesWithCount.isEmpty)
          const _EmptySectionNote(text: 'Немає категорій для відображення.')
        else
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: colorScheme.outlineVariant),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: categoriesWithCount.map((item) {
                  final progress = maxCategoryCount == 0
                      ? 0.0
                      : item.productCount / maxCategoryCount;
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                item.category.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                            Text(
                              '${item.productCount} шт.',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: colorScheme.primary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: LinearProgressIndicator(
                            value: progress,
                            minHeight: 8,
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ),
          ),

        const SizedBox(height: 20),

        _SectionHeader(
          icon: Icons.warning_amber_rounded,
          title: 'Товари з низьким запасом',
          subtitle: 'WHERE stock < $lowStockThreshold ORDER BY stock ASC',
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: AppConstants.lowStockThresholdOptions.map((threshold) {
            return ChoiceChip(
              label: Text('< $threshold шт.'),
              selected: lowStockThreshold == threshold,
              onSelected: (_) => onLowStockThresholdChanged(threshold),
            );
          }).toList(),
        ),
        const SizedBox(height: 10),
        if (lowStockProducts.isEmpty)
          _EmptySectionNote(
            text:
                'Усі товари мають достатній запас ≥ $lowStockThreshold шт..',
          )
        else
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: colorScheme.error.withValues(alpha: 0.4)),
            ),
            child: Column(
              children: [
                for (var i = 0; i < lowStockProducts.length; i++) ...[
                  ListTile(
                    leading: Icon(
                      Icons.inventory_outlined,
                      color: colorScheme.error,
                    ),
                    title: Text(
                      lowStockProducts[i].product.name,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      '${lowStockProducts[i].categoryName} '
                      '${Formatters.formatPrice(lowStockProducts[i].product.price)}',
                    ),
                    trailing: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: colorScheme.errorContainer,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '${lowStockProducts[i].product.stock} шт.',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: colorScheme.onErrorContainer,
                        ),
                      ),
                    ),
                  ),
                  if (i < lowStockProducts.length - 1) const Divider(height: 1),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _SectionHeader({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Row(
      children: [
        Icon(icon, color: colorScheme.primary, size: 22),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              Text(
                subtitle,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _EmptySectionNote extends StatelessWidget {
  final String text;

  const _EmptySectionNote({required this.text});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(
        text,
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
      ),
    );
  }
}