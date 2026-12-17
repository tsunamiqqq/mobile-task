import 'package:flutter/material.dart';

import '../constants/app_constants.dart';
import '../models/order.dart';
import '../utils/formatters.dart';

class OrdersTab extends StatelessWidget {
  final List<OrderSummary> orders;
  final bool hasProducts;
  final String? selectedStatusFilter;
  final Set<int> selectedOrderIds;
  final ValueChanged<String?> onStatusFilterChanged;
  final ValueChanged<int> onToggleOrderSelection;
  final VoidCallback onClearSelection;
  final ValueChanged<String> onBatchUpdateStatus;
  final ValueChanged<Order> onOpenOrder;
  final ValueChanged<Order> onCancelOrder;
  final VoidCallback onCreateOrder;
  final VoidCallback onSeedDemoData;

  const OrdersTab({
    super.key,
    required this.orders,
    required this.hasProducts,
    required this.selectedStatusFilter,
    required this.selectedOrderIds,
    required this.onStatusFilterChanged,
    required this.onToggleOrderSelection,
    required this.onClearSelection,
    required this.onBatchUpdateStatus,
    required this.onOpenOrder,
    required this.onCancelOrder,
    required this.onCreateOrder,
    required this.onSeedDemoData,
  });

  Color _statusBg(BuildContext context, String status) {
    final colors = Theme.of(context).colorScheme;
    switch (status) {
      case AppConstants.statusCompleted:
        return Colors.green.withValues(alpha: 0.16);
      case AppConstants.statusCancelled:
        return colors.errorContainer;
      default:
        return Colors.amber.withValues(alpha: 0.22);
    }
  }

  Color _statusFg(BuildContext context, String status) {
    final colors = Theme.of(context).colorScheme;
    switch (status) {
      case AppConstants.statusCompleted:
        return Colors.green.shade800;
      case AppConstants.statusCancelled:
        return colors.onErrorContainer;
      default:
        return Colors.orange.shade900;
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    if (!hasProducts && orders.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.receipt_long_outlined,
                size: 72,
                color: colorScheme.outline,
              ),
              const SizedBox(height: 16),
              Text(
                'Замовлень поки що немає',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              Text(
                'Додайте товари на вкладці Товари або завантажте готовий набір демо-даних.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
              ),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: onSeedDemoData,
                icon: const Icon(Icons.auto_awesome),
                label: const Text('Заповнити демо-даними'),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      children: [
        SizedBox(
          height: 52,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            children: [
              _buildFilterChip('Усі', null),
              const SizedBox(width: 8),
              _buildFilterChip('Очікують', AppConstants.statusPending),
              const SizedBox(width: 8),
              _buildFilterChip('Завершені', AppConstants.statusCompleted),
              const SizedBox(width: 8),
              _buildFilterChip('Скасовані', AppConstants.statusCancelled),
            ],
          ),
        ),
        if (selectedOrderIds.isNotEmpty)
          Container(
            width: double.infinity,
            margin: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: colorScheme.secondaryContainer,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  'Обрано: ${selectedOrderIds.length}',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: colorScheme.onSecondaryContainer,
                  ),
                ),
                FilledButton.tonal(
                  onPressed: () =>
                      onBatchUpdateStatus(AppConstants.statusCompleted),
                  child: const Text('Завершити'),
                ),
                FilledButton.tonal(
                  onPressed: () =>
                      onBatchUpdateStatus(AppConstants.statusPending),
                  child: const Text('В очікування'),
                ),
                IconButton(
                  tooltip: 'Зняти вибір',
                  icon: const Icon(Icons.close, size: 18),
                  onPressed: onClearSelection,
                ),
              ],
            ),
          ),
        Expanded(
          child: orders.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.inbox_outlined,
                          size: 64,
                          color: colorScheme.outline,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Замовлень не знайдено',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 12),
                        if (selectedStatusFilter == null && hasProducts)
                          FilledButton.icon(
                            onPressed: onCreateOrder,
                            icon: const Icon(Icons.add),
                            label: const Text('Створити замовлення'),
                          ),
                      ],
                    ),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 88),
                  itemCount: orders.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final summary = orders[index];
                    final order = summary.order;
                    final canSelect =
                        order.status != AppConstants.statusCancelled &&
                            order.id != null;
                    final isSelected =
                        order.id != null && selectedOrderIds.contains(order.id);

                    return Card(
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: BorderSide(
                          color: isSelected
                              ? colorScheme.primary
                              : colorScheme.outlineVariant,
                          width: isSelected ? 1.5 : 1,
                        ),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: () => onOpenOrder(order),
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Row(
                            children: [
                              if (canSelect)
                                Checkbox(
                                  value: isSelected,
                                  onChanged: (_) =>
                                      onToggleOrderSelection(order.id!),
                                )
                              else
                                const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            'Замовлення #${order.id}',
                                            style: Theme.of(context)
                                                .textTheme
                                                .titleMedium
                                                ?.copyWith(
                                                  fontWeight: FontWeight.w600,
                                                ),
                                          ),
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 4,
                                          ),
                                          decoration: BoxDecoration(
                                            color: _statusBg(
                                              context,
                                              order.status,
                                            ),
                                            borderRadius:
                                                BorderRadius.circular(20),
                                          ),
                                          child: Text(
                                            AppConstants.statusLabel(
                                              order.status,
                                            ),
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w600,
                                              color: _statusFg(
                                                context,
                                                order.status,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    Row(
                                      children: [
                                        Text(
                                          Formatters.formatPrice(
                                            order.totalAmount,
                                          ),
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            color: colorScheme.primary,
                                            fontSize: 15,
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Text(
                                          'Користувач #${order.userId}',
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodySmall
                                              ?.copyWith(
                                                color: colorScheme
                                                    .onSurfaceVariant,
                                              ),
                                        ),
                                        const SizedBox(width: 12),
                                        Text(
                                          'Позицій: ${summary.itemsCount}',
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodySmall
                                              ?.copyWith(
                                                color: colorScheme
                                                    .onSurfaceVariant,
                                              ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      Formatters.formatDateTime(order.createdAt),
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall
                                          ?.copyWith(
                                            color: colorScheme.onSurfaceVariant,
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                              if (order.status != AppConstants.statusCancelled)
                                IconButton(
                                  tooltip: 'Скасувати замовлення',
                                  icon: Icon(
                                    Icons.cancel_outlined,
                                    color: colorScheme.error,
                                  ),
                                  onPressed: () => onCancelOrder(order),
                                ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildFilterChip(String label, String? status) {
    return FilterChip(
      label: Text(label),
      selected: selectedStatusFilter == status,
      onSelected: (_) => onStatusFilterChanged(status),
    );
  }
}
