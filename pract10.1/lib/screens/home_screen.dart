import 'package:flutter/material.dart';

import '../constants/app_constants.dart';
import '../models/category.dart';
import '../models/product.dart';
import '../repositories/catalog_repository.dart';
import '../widgets/category_form_dialog.dart';
import '../widgets/price_update_dialog.dart';
import '../widgets/product_form_dialog.dart';
import 'all_products_tab.dart';
import 'categories_tab.dart';
import 'category_products_screen.dart';
import 'statistics_tab.dart';

class HomeScreen extends StatefulWidget {
  final CatalogRepository repository;

  const HomeScreen({super.key, required this.repository});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedTabIndex = 0;
  bool _isLoading = true;

  List<CategoryWithCount> _categoriesWithCount = [];
  List<ProductWithCategory> _productsWithCategory = [];
  List<CategoryMaxPrice> _mostExpensiveByCategory = [];
  List<ProductWithCategory> _lowStockProducts = [];
  double _totalStockValue = 0.0;
  int _totalProductsCount = 0;

  final TextEditingController _searchController = TextEditingController();
  int? _selectedCategoryFilterId;
  int _lowStockThreshold = AppConstants.defaultLowStockThreshold;

  List<Category> get _categories =>
      _categoriesWithCount.map((item) => item.category).toList();

  @override
  void initState() {
    super.initState();
    _loadAllData();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadAllData() async {
    try {
      final results = await Future.wait([
        widget.repository.getCategoriesWithCountTyped(),
        widget.repository.getProductsWithCategoryTyped(
          searchQuery: _searchController.text,
          categoryId: _selectedCategoryFilterId,
        ),
        widget.repository.getMostExpensiveByCategoryTyped(),
        widget.repository.getTotalStockValue(),
        widget.repository.getLowStockProductsWithCategory(_lowStockThreshold),
        widget.repository.getAllProducts(),
      ]);

      if (!mounted) return;
      final categories = results[0] as List<CategoryWithCount>;

      if (_selectedCategoryFilterId != null &&
          !categories.any((c) => c.category.id == _selectedCategoryFilterId)) {
        _selectedCategoryFilterId = null;
      }

      setState(() {
        _categoriesWithCount = categories;
        _productsWithCategory = results[1] as List<ProductWithCategory>;
        _mostExpensiveByCategory = results[2] as List<CategoryMaxPrice>;
        _totalStockValue = results[3] as double;
        _lowStockProducts = results[4] as List<ProductWithCategory>;
        _totalProductsCount = (results[5] as List<Product>).length;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      _showMessage(e.toString(), isError: true);
    }
  }

  Future<void> _reloadFilteredProducts() async {
    try {
      final filtered = await widget.repository.getProductsWithCategoryTyped(
        searchQuery: _searchController.text,
        categoryId: _selectedCategoryFilterId,
      );
      if (!mounted) return;
      setState(() => _productsWithCategory = filtered);
    } catch (e) {
      if (!mounted) return;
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

  Future<void> _addOrEditCategory({Category? existing}) async {
    final result = await showDialog<Category>(
      context: context,
      builder: (_) => CategoryFormDialog(existingCategory: existing),
    );
    if (result == null) return;

    try {
      if (existing == null) {
        await widget.repository.insertCategory(result);
        _showMessage('Категорію "${result.name}" додано.');
      } else {
        await widget.repository.updateCategory(result);
        _showMessage('Категорію "${result.name}" оновлено.');
      }
      await _loadAllData();
    } catch (e) {
      _showMessage(e.toString(), isError: true);
    }
  }

  Future<void> _deleteCategory(CategoryWithCount item) async {
    final category = item.category;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Видалити категорію?'),
        content: Text(
          item.productCount > 0
              ? 'Увага! Категорія "${category.name}" містить ${item.productCount} продукт(ів).\n\n'
                  'Завдяки обмеженню FOREIGN KEY усі повʼязані продукти будуть автоматично видалені з бази даних.'
              : 'Ви впевнені, що хочете видалити порожню категорію "${category.name}"?',
        ),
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

    if (confirmed != true || category.id == null) return;

    try {
      await widget.repository.deleteCategory(category.id!);
      if (_selectedCategoryFilterId == category.id) {
        _selectedCategoryFilterId = null;
      }
      _showMessage(
        item.productCount > 0
            ? 'Категорію "${category.name}" та ${item.productCount} продукт(ів) видалено каскадно.'
            : 'Категорію "${category.name}" видалено.',
      );
      await _loadAllData();
    } catch (e) {
      _showMessage(e.toString(), isError: true);
    }
  }

  Future<void> _bulkUpdatePrices(CategoryWithCount item) async {
    if (item.productCount == 0) {
      _showMessage('У категорії "${item.category.name}" ще немає продуктів.');
      return;
    }

    final multiplier = await showDialog<double>(
      context: context,
      builder: (_) => PriceUpdateDialog(categoryName: item.category.name),
    );
    if (multiplier == null || item.category.id == null) return;

    try {
      final updatedCount = await widget.repository.updatePricesInCategory(
        item.category.id!,
        multiplier,
      );
      _showMessage(
        'Ціни оновлено для $updatedCount продукт(ів) у категорії "${item.category.name}".',
      );
      await _loadAllData();
    } catch (e) {
      _showMessage(e.toString(), isError: true);
    }
  }

  Future<void> _openCategoryProducts(Category category) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => CategoryProductsScreen(
          category: category,
          repository: widget.repository,
        ),
      ),
    );
    if (changed == true) {
      await _loadAllData();
    }
  }

  Future<void> _addOrEditProduct({Product? existing}) async {
    if (_categories.isEmpty) {
      _showMessage(
        'Спочатку додайте хоча б одну категорію.',
        isError: true,
      );
      return;
    }

    final result = await showDialog<Product>(
      context: context,
      builder: (_) => ProductFormDialog(
        categories: _categories,
        existingProduct: existing,
        initialCategoryId: _selectedCategoryFilterId,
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
      await _loadAllData();
    } catch (e) {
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
      _showMessage('Продукт ${product.name} видалено.');
      await _loadAllData();
    } catch (e) {
      _showMessage(e.toString(), isError: true);
    }
  }

  Future<void> _seedDemoData() async {
    try {
      await widget.repository.seedDemoData();
      _showMessage('Демонстраційні категорії та продукти додано.');
      await _loadAllData();
    } catch (e) {
      _showMessage(e.toString(), isError: true);
    }
  }

  String get _currentTitle {
    switch (_selectedTabIndex) {
      case 0:
        return 'Категорії продуктів';
      case 1:
        return 'Усі продукти';
      case 2:
        return 'Статистика каталогу';
      default:
        return AppConstants.appTitle;
    }
  }

  Widget? _buildFloatingActionButton() {
    if (_selectedTabIndex == 0) {
      return FloatingActionButton.extended(
        onPressed: () => _addOrEditCategory(),
        icon: const Icon(Icons.create_new_folder_outlined),
        label: const Text('Категорія'),
      );
    }
    if (_selectedTabIndex == 1) {
      return FloatingActionButton.extended(
        onPressed: () => _addOrEditProduct(),
        icon: const Icon(Icons.add),
        label: const Text('Продукт'),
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
          if (_categoriesWithCount.isEmpty)
            IconButton(
              tooltip: 'Заповнити демо-даними',
              icon: const Icon(Icons.auto_awesome),
              onPressed: _seedDemoData,
            ),
          IconButton(
            tooltip: 'Оновити дані з SQLite',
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
                CategoriesTab(
                  categoriesWithCount: _categoriesWithCount,
                  onAddCategory: () => _addOrEditCategory(),
                  onSeedDemoData: _seedDemoData,
                  onOpenCategory: _openCategoryProducts,
                  onEditCategory: (c) => _addOrEditCategory(existing: c),
                  onBulkUpdatePrices: _bulkUpdatePrices,
                  onDeleteCategory: _deleteCategory,
                ),
                AllProductsTab(
                  products: _productsWithCategory,
                  categories: _categories,
                  searchController: _searchController,
                  selectedCategoryId: _selectedCategoryFilterId,
                  onSearchChanged: (_) => _reloadFilteredProducts(),
                  onCategoryFilterChanged: (id) {
                    setState(() => _selectedCategoryFilterId = id);
                    _reloadFilteredProducts();
                  },
                  onEditProduct: (p) => _addOrEditProduct(existing: p),
                  onDeleteProduct: _deleteProduct,
                ),
                StatisticsTab(
                  totalStockValue: _totalStockValue,
                  totalProductsCount: _totalProductsCount,
                  categoriesWithCount: _categoriesWithCount,
                  mostExpensiveByCategory: _mostExpensiveByCategory,
                  lowStockProducts: _lowStockProducts,
                  lowStockThreshold: _lowStockThreshold,
                  onLowStockThresholdChanged: (threshold) {
                    setState(() => _lowStockThreshold = threshold);
                    _loadAllData();
                  },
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
            icon: Icon(Icons.category_outlined),
            selectedIcon: Icon(Icons.category),
            label: 'Категорії',
          ),
          NavigationDestination(
            icon: Icon(Icons.inventory_2_outlined),
            selectedIcon: Icon(Icons.inventory_2),
            label: 'Продукти',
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