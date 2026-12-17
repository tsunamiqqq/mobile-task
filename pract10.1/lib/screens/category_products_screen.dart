import 'package:flutter/material.dart';

import '../constants/app_constants.dart';
import '../models/category.dart';
import '../models/product.dart';
import '../repositories/catalog_repository.dart';
import '../utils/formatters.dart';
import '../widgets/price_update_dialog.dart';
import '../widgets/product_form_dialog.dart';

class CategoryProductsScreen extends StatefulWidget {
  final Category category;
  final CatalogRepository repository;

  const CategoryProductsScreen({
    super.key,
    required this.category,
    required this.repository,
  });

  @override
  State<CategoryProductsScreen> createState() => _CategoryProductsScreenState();
}

class _CategoryProductsScreenState extends State<CategoryProductsScreen> {
  List<Product> _products = [];
  List<Category> _allCategories = [];
  bool _isLoading = true;
  bool _hasChanged = false;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    try {
      final results = await Future.wait([
        widget.repository.getProductsByCategory(widget.category.id!),
        widget.repository.getAllCategories(),
      ]);
      if (!mounted) return;
      setState(() {
        _products = results[0] as List<Product>;
        _allCategories = results[1] as List<Category>;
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

  Future<void> _addOrEditProduct({Product? existing}) async {
    final result = await showDialog<Product>(
      context: context,
      builder: (_) => ProductFormDialog(
        categories: _allCategories,
        existingProduct: existing,
        initialCategoryId: widget.category.id,
      ),
    );
    if (result == null) return;

    try {
      if (existing == null) {
        await widget.repository.insertProduct(result);
        _showMessage('Продукт ${result.name} додано.');
      } else {
        await widget.repository.updateProduct(result);
        _showMessage('Продукт ${result.name} оновлено.');
      }
      _hasChanged = true;
      await _loadData();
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
      await widget.repository.updateProduct(updated);
      _hasChanged = true;
    } catch (e) {
      if (index != -1 && mounted) {
        setState(() {
          _products[index] = product;
        });
      }
      _showMessage(e.toString(), isError: true);
    }
  }

  Future<void> _deleteProduct(Product product) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Видалити продукт?'),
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
    if (confirmed != true || product.id == null) return;

    try {
      await widget.repository.deleteProduct(product.id!);
      _hasChanged = true;
      _showMessage('Продукт ${product.name} видалено.');
      await _loadData();
    } catch (e) {
      _showMessage(e.toString(), isError: true);
    }
  }

  Future<void> _bulkUpdatePrices() async {
    if (_products.isEmpty) {
      _showMessage('У цій категорії ще немає продуктів для оновлення цін.');
      return;
    }

    final multiplier = await showDialog<double>(
      context: context,
      builder: (_) => PriceUpdateDialog(categoryName: widget.category.name),
    );
    if (multiplier == null) return;

    try {
      final updatedCount = await widget.repository.updatePricesInCategory(
        widget.category.id!,
        multiplier,
      );
      _hasChanged = true;
      _showMessage('Оновлено ціни для $updatedCount продуктів.');
      await _loadData();
    } catch (e) {
      _showMessage(e.toString(), isError: true);
    }
  }

  double get _categoryTotalValue =>
      _products.fold(0.0, (sum, item) => sum + item.totalValue);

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
          title: Text(widget.category.name),
          actions: [
            IconButton(
              tooltip: 'Масово оновити ціни в категорії',
              icon: const Icon(Icons.price_change_outlined),
              onPressed: _bulkUpdatePrices,
            ),
          ],
        ),
        body: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : Column(
                children: [
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: colorScheme.primaryContainer.withValues(
                        alpha: 0.45,
                      ),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (widget.category.description.isNotEmpty) ...[
                          Text(
                            widget.category.description,
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                          const SizedBox(height: 10),
                        ],
                        Wrap(
                          spacing: 12,
                          runSpacing: 8,
                          children: [
                            Chip(
                              avatar: const Icon(
                                Icons.inventory_2_outlined,
                                size: 18,
                              ),
                              label: Text('Товарів: ${_products.length}'),
                            ),
                            Chip(
                              avatar: const Icon(
                                Icons.account_balance_wallet_outlined,
                                size: 18,
                              ),
                              label: Text(
                                'Вартість: ${Formatters.formatPrice(_categoryTotalValue)}',
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: _products.isEmpty
                        ? Center(
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.shopping_bag_outlined,
                                    size: 64,
                                    color: colorScheme.outline,
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    'У цій категорії ще немає продуктів',
                                    style:
                                        Theme.of(context).textTheme.titleMedium,
                                  ),
                                  const SizedBox(height: 8),
                                  const Text(
                                    'Натисніть кнопку нижче, щоб додати перший товар.',
                                    textAlign: TextAlign.center,
                                  ),
                                ],
                              ),
                            ),
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
                            itemCount: _products.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 10),
                            itemBuilder: (context, index) {
                              final product = _products[index];
                              final isLowStock = product.stock <
                                  AppConstants.defaultLowStockThreshold;

                              return Card(
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                  side: BorderSide(
                                    color: colorScheme.outlineVariant,
                                  ),
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.all(14),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  product.name,
                                                  style: Theme.of(context)
                                                      .textTheme
                                                      .titleMedium
                                                      ?.copyWith(
                                                        fontWeight:
                                                            FontWeight.w600,
                                                      ),
                                                ),
                                                const SizedBox(height: 4),
                                                Text(
                                                  Formatters.formatPrice(
                                                    product.price,
                                                  ),
                                                  style: Theme.of(context)
                                                      .textTheme
                                                      .titleSmall
                                                      ?.copyWith(
                                                        color:
                                                            colorScheme.primary,
                                                        fontWeight:
                                                            FontWeight.bold,
                                                      ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          IconButton(
                                            tooltip: 'Редагувати',
                                            icon: const Icon(
                                              Icons.edit_outlined,
                                            ),
                                            onPressed: () => _addOrEditProduct(
                                              existing: product,
                                            ),
                                          ),
                                          IconButton(
                                            tooltip: 'Видалити',
                                            icon: Icon(
                                              Icons.delete_outline,
                                              color: colorScheme.error,
                                            ),
                                            onPressed: () =>
                                                _deleteProduct(product),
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
                                                  : colorScheme
                                                      .secondaryContainer,
                                              borderRadius:
                                                  BorderRadius.circular(20),
                                            ),
                                            child: Text(
                                              'Залишок: ${product.stock} шт.',
                                              style: TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w600,
                                                color: isLowStock
                                                    ? colorScheme
                                                        .onErrorContainer
                                                    : colorScheme
                                                        .onSecondaryContainer,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          IconButton.outlined(
                                            visualDensity:
                                                VisualDensity.compact,
                                            tooltip: 'Зменшити залишок',
                                            icon: const Icon(
                                              Icons.remove,
                                              size: 16,
                                            ),
                                            onPressed: product.stock > 0
                                                ? () =>
                                                    _adjustStock(product, -1)
                                                : null,
                                          ),
                                          const SizedBox(width: 4),
                                          IconButton.outlined(
                                            visualDensity:
                                                VisualDensity.compact,
                                            tooltip: 'Збільшити залишок',
                                            icon: const Icon(
                                              Icons.add,
                                              size: 16,
                                            ),
                                            onPressed: () =>
                                                _adjustStock(product, 1),
                                          ),
                                          const Spacer(),
                                          Text(
                                            Formatters.formatDateTime(
                                              product.createdAt,
                                            ),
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
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => _addOrEditProduct(),
          icon: const Icon(Icons.add),
          label: const Text('Додати продукт'),
        ),
      ),
    );
  }
}