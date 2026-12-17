import 'package:flutter/material.dart';

import '../constants/app_constants.dart';
import '../models/order.dart';
import '../repositories/order_service.dart';
import '../utils/formatters.dart';

class OrderDetailsScreen extends StatefulWidget {
  final int orderId;
  final OrderService orderService;

  const OrderDetailsScreen({
    super.key,
    required this.orderId,
    required this.orderService,
  });

  @override
  State<OrderDetailsScreen> createState() => _OrderDetailsScreenState();
}

class _OrderDetailsScreenState extends State<OrderDetailsScreen> {
  OrderDetails? _details;
  bool _isLoading = true;
  bool _hasChanged = false;

  @override
  void initState() {
    super.initState();
    _loadDetails();
  }

  Future<void> _loadDetails() async {
    try {
      final details =
          await widget.orderService.getOrderDetailsTyped(widget.orderId);
      if (!mounted) return;
      setState(() {
        _details = details;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      _showMessage(e.toString(), isError: true);
    }
  }

  void _showMessage(String text, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(text),
        backgroundColor: isError ? Theme.of(context).colorScheme.error : null,
      ),
    );
  }

  Future<void> _completeOrder() async {
    try {
      await widget.orderService.updateOrdersStatus(
        [widget.orderId],
        AppConstants.statusCompleted,
      );
      _hasChanged = true;
      _showMessage('Замовлення #${widget.orderId} завершено.');
      await _loadDetails();
    } catch (e) {
      _showMessage(e.toString(), isError: true);
    }
  }

  Future<void> _cancelOrder() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Скасувати замовлення?'),
        content: Text(
          'Замовлення #${widget.orderId} буде скасовано, а всі товари автоматично повернуться на склад.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Назад'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Theme.of(context).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Скасувати замовлення'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await widget.orderService.cancelOrder(widget.orderId);
      _hasChanged = true;
      _showMessage(
        'Замовлення #${widget.orderId} скасовано, товари повернуто на склад.',
      );
      await _loadDetails();
    } catch (e) {
      _showMessage(e.toString(), isError: true);
    }
  }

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

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          Navigator.of(context).pop(_hasChanged);
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text('Замовлення #${widget.orderId}'),
        ),
        body: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _details == null
                ? const Center(child: Text('Замовлення не знайдено'))
                : ListView(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
                    children: [
                      Card(
                        elevation: 0,
                        color:
                            colorScheme.primaryContainer.withValues(alpha: 0.4),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'Користувач #${_details!.order.userId}',
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium
                                        ?.copyWith(fontWeight: FontWeight.w600),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: _statusBg(
                                        context,
                                        _details!.order.status,
                                      ),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      AppConstants.statusLabel(
                                        _details!.order.status,
                                      ),
                                      style: TextStyle(
                                        fontWeight: FontWeight.w600,
                                        color: _statusFg(
                                          context,
                                          _details!.order.status,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Дата: ${Formatters.formatDateTime(_details!.order.createdAt)}',
                                style: Theme.of(context).textTheme.bodyMedium,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Позицій: ${_details!.itemsCount}',
                                style: Theme.of(context).textTheme.bodyMedium,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                Formatters.formatPrice(
                                  _details!.order.totalAmount,
                                ),
                                style: Theme.of(context)
                                    .textTheme
                                    .headlineSmall
                                    ?.copyWith(
                                      fontWeight: FontWeight.bold,
                                      color: colorScheme.primary,
                                    ),
                              ),
                              if (_details!.order.status !=
                                  AppConstants.statusCancelled) ...[
                                const SizedBox(height: 16),
                                Wrap(
                                  spacing: 10,
                                  runSpacing: 10,
                                  children: [
                                    if (_details!.order.status ==
                                        AppConstants.statusPending)
                                      FilledButton.icon(
                                        onPressed: _completeOrder,
                                        icon: const Icon(Icons.check_circle_outline),
                                        label: const Text('Завершити'),
                                      ),
                                    OutlinedButton.icon(
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: colorScheme.error,
                                      ),
                                      onPressed: _cancelOrder,
                                      icon: const Icon(Icons.cancel_outlined),
                                      label: const Text('Скасувати замовлення'),
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      Text(
                        'Склад замовлення',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                      const SizedBox(height: 10),
                      Card(
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                          side: BorderSide(color: colorScheme.outlineVariant),
                        ),
                        child: Column(
                          children: [
                            for (var i = 0; i < _details!.items.length; i++) ...[
                              ListTile(
                                leading: CircleAvatar(
                                  backgroundColor:
                                      colorScheme.secondaryContainer,
                                  foregroundColor:
                                      colorScheme.onSecondaryContainer,
                                  child: Text('${_details!.items[i].item.quantity}'),
                                ),
                                title: Text(
                                  _details!.items[i].productName,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                subtitle: Text(
                                  '${Formatters.formatPrice(_details!.items[i].item.price)} x ${_details!.items[i].item.quantity} шт.',
                                ),
                                trailing: Text(
                                  Formatters.formatPrice(
                                    _details!.items[i].item.subtotal,
                                  ),
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: colorScheme.primary,
                                  ),
                                ),
                              ),
                              if (i < _details!.items.length - 1)
                                const Divider(height: 1),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
      ),
    );
  }
}
