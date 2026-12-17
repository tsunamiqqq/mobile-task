import 'package:flutter/material.dart';

import '../models/order.dart';
import '../models/product.dart';
import '../utils/formatters.dart';
import '../widgets/summary_metric_card.dart';

class StatisticsTab extends StatelessWidget {
  final SalesStats salesStats;
  final List<TopProduct> topProducts;

  const StatisticsTab({
    super.key,
    required this.salesStats,
    required this.topProducts,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final maxSold = topProducts.fold<int>(
      0,
      (maxVal, item) => item.totalSold > maxVal ? item.totalSold : maxVal,
    );

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      children: [
        SummaryMetricCard(
          icon: Icons.payments_outlined,
          label: 'Загальний дохід',
          value: Formatters.formatPrice(salesStats.revenue),
          accentColor: colorScheme.primary,
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: SummaryMetricCard(
                icon: Icons.receipt_long_outlined,
                label: 'Всього замовлень',
                value: '${salesStats.totalOrders}',
                accentColor: Colors.indigo,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: SummaryMetricCard(
                icon: Icons.check_circle_outline,
                label: 'Завершені',
                value: '${salesStats.completedOrders}',
                accentColor: Colors.green,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: SummaryMetricCard(
                icon: Icons.schedule_outlined,
                label: 'Очікують',
                value: '${salesStats.pendingOrders}',
                accentColor: Colors.orange,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: SummaryMetricCard(
                icon: Icons.cancel_outlined,
                label: 'Скасовані',
                value: '${salesStats.cancelledOrders}',
                accentColor: colorScheme.error,
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            Icon(
              Icons.trending_up_outlined,
              color: colorScheme.primary,
              size: 22,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Найпопулярніші товари',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  Text(
                    'INNER JOIN + GROUP BY + SUM(quantity)',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (topProducts.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(
              'Завершіть хоча б одне замовлення для формування рейтингу продажів.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
            ),
          )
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
                children: [
                  for (var i = 0; i < topProducts.length; i++) ...[
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 16,
                          backgroundColor: colorScheme.primaryContainer,
                          foregroundColor: colorScheme.onPrimaryContainer,
                          child: Text('${i + 1}'),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(
                                      topProducts[i].product.name,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  Text(
                                    'Продано: ${topProducts[i].totalSold} шт.',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: colorScheme.primary,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${Formatters.formatPrice(topProducts[i].product.price)}. Залишок: ${topProducts[i].product.stock} шт.',
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(
                                      color: colorScheme.onSurfaceVariant,
                                    ),
                              ),
                              const SizedBox(height: 6),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: LinearProgressIndicator(
                                  value: maxSold == 0
                                      ? 0.0
                                      : topProducts[i].totalSold / maxSold,
                                  minHeight: 7,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    if (i < topProducts.length - 1) const SizedBox(height: 14),
                  ],
                ],
              ),
            ),
          ),
      ],
    );
  }
}
