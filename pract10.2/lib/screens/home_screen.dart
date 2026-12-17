import 'package:flutter/material.dart';

import '../constants/app_constants.dart';
import '../models/order.dart';
import '../models/product.dart';
import '../repositories/order_service.dart';
import '../widgets/create_order_dialog.dart';
import '../widgets/delete_old_orders_dialog.dart';
import '../widgets/product_form_dialog.dart';
import 'order_details_screen.dart';
import 'orders_tab.dart';
import 'products_tab.dart';
import 'statistics_tab.dart';

class HomeScreen extends StatefulWidget {
  final OrderService orderService;

  const HomeScreen({super.key, required this.orderService});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedTabIndex = 0;
  bool _isLoading = true;

  List<OrderSummary> _orders = [];
  List<Product> _products = [];
  SalesStats _salesStats = SalesStats.empty;
  List<TopProduct> _topProducts = [];

  String? _selectedStatusFilter;
  final Set<int> _selectedOrderIds = {};

  @override
  void initState() {
    super.initState();
    _loadAllData();
  }

  Future<void> _loadAllData() async {
    try {
      final results = await Future.wait([
        widget.orderService.getAllOrders(statusFilter: _selectedStatusFilter),
        widget.orderService.getAllProducts(),
        widget.orderService.getSalesStatsTyped(),
        widget.orderService
            .getTopProductsTyped(AppConstants.defaultTopProductsLimit),
      ]);

      if (!mounted) return;
      final loadedOrders = results[0] as List<OrderSummary>;
      final validSelectableIds = loadedOrders
          .where((o) =>
              o.order.id != null &&
              o.order.status != AppConstants.statusCancelled)
          .map((o) => o.order.id!)
          .toSet();

      setState(() {
        _orders = loadedOrders;
        _products = results[1] as List<Product>;
        _salesStats = results[2] as SalesStats;
        _topProducts = results[3] as List<TopProduct>;
        _selectedOrderIds.retainAll(validSelectableIds);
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

  Future<void> _createOrder() async {
    if (_products.isEmpty) {
      _showMessage('Спочатку додайте хоча б один товар.', isError: true);
      return;
    }

    final result = await showDialog<CreateOrderResult>(
      context: context,
      builder: (_) => CreateOrderDialog(products: _products),
    );
    if (result == null) return;

    try {
      final orderId = await widget.orderService.createOrder(
        result.userId,
        result.items,
      );
      _showMessage('Замовлення #$orderId створено.');
      await _loadAllData();
    } catch (e) {
      _showMessage(e.toString(), isError: true);
    }
  }

  Future<void> _openOrderDetails(Order order) async {
    if (order.id == null) return;
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => OrderDetailsScreen(
          orderId: order.id!,
          orderService: widget.orderService,
        ),
      ),
    );
    if (changed == true) {
      await _loadAllData();
    }
  }

  Future<void> _cancelOrder(Order order) async {
    if (order.id == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Скасувати замовлення?'),
        content: Text(
          'Замовлення #${order.id} буде скасовано, а всі товари автоматично повернуться на склад.',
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
      await widget.orderService.cancelOrder(order.id!);
      _showMessage(
        'Замовлення #${order.id} скасовано, товари повернуто на склад.',
      );
      await _loadAllData();
    } catch (e) {
      _showMessage(e.toString(), isError: true);
    }
  }

  Future<void> _batchUpdateStatus(String status) async {
    final ids = _selectedOrderIds.toList();
    if (ids.isEmpty) return;

    try {
      await widget.orderService.updateOrdersStatus(ids, status);
      _selectedOrderIds.clear();
      _showMessage(
        'Статус оновлено для ${ids.length} замовлень: ${AppConstants.statusLabel(status)}.',
      );
      await _loadAllData();
    } catch (e) {
      _showMessage(e.toString(), isError: true);
    }
  }

  Future<void> _deleteOldOrders() async {
    final cutoff = await showDialog<DateTime>(
      context: context,
      builder: (_) => const DeleteOldOrdersDialog(),
    );
    if (cutoff == null) return;

    try {
      final deletedCount = await widget.orderService.deleteOldOrders(cutoff);
      _showMessage(
        deletedCount > 0
            ? 'Видалено старих замовлень: $deletedCount.'
            : 'Завершених замовлень за цей період не знайдено.',
      );
      await _loadAllData();
    } catch (e) {
      _showMessage(e.toString(), isError: true);
    }
  }

  Future<void> _addOrEditProduct({Product? existing}) async {
    final result = await showDialog<Product>(
      context: context,
      builder: (_) => ProductFormDialog(existingProduct: existing),
    );
    if (result == null) return;

    try {
      if (existing == null) {
        await widget.orderService.insertProduct(result);
        _showMessage('Товар ${result.name} додано.');
      } else {
        await widget.orderService.updateProduct(result);
        _showMessage('Товар ${result.name} оновлено.');
      }
      await _loadAllData();
    } catch (e) {
      _showMessage(e.toString(), isError: true);
    }
  }

  Future<void> _deleteProduct(Product product) async {
    if (product.id == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Видалити товар?'),
        content: Text('Ви впевнені, що хочете видалити ${product.name}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Скасувати'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Theme.of(context).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Видалити'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await widget.orderService.deleteProduct(product.id!);
      _showMessage('Товар ${product.name} видалено.');
      await _loadAllData();
    } catch (e) {
      _showMessage(e.toString(), isError: true);
    }
  }

  Future<void> _adjustStock(Product product, int delta) async {
    final nextStock = product.stock + delta;
    if (nextStock < 0) return;

    final updated = product.copyWith(stock: nextStock);
    final index = _products.indexWhere((p) => p.id == product.id);
    if (index != -1) {
      setState(() {
        _products[index] = updated;
      });
    }

    try {
      await widget.orderService.updateProduct(updated);
    } catch (e) {
      if (index != -1 && mounted) {
        setState(() {
          _products[index] = product;
        });
      }
      _showMessage(e.toString(), isError: true);
    }
  }

  Future<void> _seedDemoData() async {
    try {
      await widget.orderService.seedDemoData();
      _showMessage('Демонстраційні товари та замовлення додано.');
      await _loadAllData();
    } catch (e) {
      _showMessage(e.toString(), isError: true);
    }
  }

  String get _currentTitle {
    switch (_selectedTabIndex) {
      case 0:
        return 'Замовлення';
      case 1:
        return 'Товари на складі';
      case 2:
        return 'Статистика продажів';
      default:
        return AppConstants.appTitle;
    }
  }

  Widget? _buildFloatingActionButton() {
    if (_selectedTabIndex == 0 && _products.isNotEmpty) {
      return FloatingActionButton.extended(
        onPressed: _createOrder,
        icon: const Icon(Icons.add_shopping_cart),
        label: const Text('Нове замовлення'),
      );
    }
    if (_selectedTabIndex == 1) {
      return FloatingActionButton.extended(
        onPressed: () => _addOrEditProduct(),
        icon: const Icon(Icons.add),
        label: const Text('Товар'),
      );
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_currentTitle),
        actions: [
          if (_selectedTabIndex == 0 && _orders.isNotEmpty)
            IconButton(
              tooltip: 'Видалити старі замовлення',
              icon: const Icon(Icons.delete_sweep_outlined),
              onPressed: _deleteOldOrders,
            ),
          if (_products.isEmpty)
            IconButton(
              tooltip: 'Заповнити демо-даними',
              icon: const Icon(Icons.auto_awesome),
              onPressed: _seedDemoData,
            ),
          IconButton(
            tooltip: 'Оновити дані',
            icon: const Icon(Icons.refresh),
            onPressed: _loadAllData,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : IndexedStack(
              index: _selectedTabIndex,
              children: [
                OrdersTab(
                  orders: _orders,
                  hasProducts: _products.isNotEmpty,
                  selectedStatusFilter: _selectedStatusFilter,
                  selectedOrderIds: _selectedOrderIds,
                  onStatusFilterChanged: (status) {
                    setState(() => _selectedStatusFilter = status);
                    _loadAllData();
                  },
                  onToggleOrderSelection: (id) {
                    setState(() {
                      if (_selectedOrderIds.contains(id)) {
                        _selectedOrderIds.remove(id);
                      } else {
                        _selectedOrderIds.add(id);
                      }
                    });
                  },
                  onClearSelection: () {
                    setState(() => _selectedOrderIds.clear());
                  },
                  onBatchUpdateStatus: _batchUpdateStatus,
                  onOpenOrder: _openOrderDetails,
                  onCancelOrder: _cancelOrder,
                  onCreateOrder: _createOrder,
                  onSeedDemoData: _seedDemoData,
                ),
                ProductsTab(
                  products: _products,
                  onAddProduct: () => _addOrEditProduct(),
                  onSeedDemoData: _seedDemoData,
                  onEditProduct: (p) => _addOrEditProduct(existing: p),
                  onDeleteProduct: _deleteProduct,
                  onAdjustStock: _adjustStock,
                ),
                StatisticsTab(
                  salesStats: _salesStats,
                  topProducts: _topProducts,
                ),
              ],
            ),
      floatingActionButton: _buildFloatingActionButton(),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedTabIndex,
        onDestinationSelected: (index) {
          setState(() => _selectedTabIndex = index);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long),
            label: 'Замовлення',
          ),
          NavigationDestination(
            icon: Icon(Icons.inventory_2_outlined),
            selectedIcon: Icon(Icons.inventory_2),
            label: 'Товари',
          ),
          NavigationDestination(
            icon: Icon(Icons.analytics_outlined),
            selectedIcon: Icon(Icons.analytics),
            label: 'Статистика',
          ),
        ],
      ),
    );
  }
}
