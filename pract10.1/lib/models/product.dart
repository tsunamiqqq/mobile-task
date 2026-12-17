import '../constants/db_constants.dart';

class Product {
  final int? id;
  final String name;
  final double price;
  final int categoryId;
  final int stock;
  final DateTime createdAt;

  const Product({
    this.id,
    required this.name,
    required this.price,
    required this.categoryId,
    required this.stock,
    required this.createdAt,
  });

  double get totalValue => price * stock;

  Product copyWith({
    int? id,
    String? name,
    double? price,
    int? categoryId,
    int? stock,
    DateTime? createdAt,
  }) {
    return Product(
      id: id ?? this.id,
      name: name ?? this.name,
      price: price ?? this.price,
      categoryId: categoryId ?? this.categoryId,
      stock: stock ?? this.stock,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) DbConstants.colProductId: id,
      DbConstants.colProductName: name,
      DbConstants.colProductPrice: price,
      DbConstants.colProductCategoryId: categoryId,
      DbConstants.colProductStock: stock,
      DbConstants.colProductCreatedAt: createdAt.toIso8601String(),
    };
  }

  factory Product.fromMap(Map<String, dynamic> map) {
    return Product(
      id: map[DbConstants.colProductId] as int?,
      name: map[DbConstants.colProductName] as String,
      price: (map[DbConstants.colProductPrice] as num).toDouble(),
      categoryId: (map[DbConstants.colProductCategoryId] as num).toInt(),
      stock: (map[DbConstants.colProductStock] as num).toInt(),
      createdAt: DateTime.parse(map[DbConstants.colProductCreatedAt] as String),
    );
  }

  @override
  String toString() =>
      'Product(id: $id, name: $name, price: $price, categoryId: $categoryId, stock: $stock)';
}

class ProductWithCategory {
  final Product product;
  final String categoryName;

  const ProductWithCategory({
    required this.product,
    required this.categoryName,
  });

  factory ProductWithCategory.fromMap(Map<String, dynamic> map) {
    return ProductWithCategory(
      product: Product.fromMap(map),
      categoryName: map[DbConstants.aliasCategoryName] as String,
    );
  }
}

class CategoryMaxPrice {
  final String categoryName;
  final String productName;
  final double maxPrice;

  const CategoryMaxPrice({
    required this.categoryName,
    required this.productName,
    required this.maxPrice,
  });

  factory CategoryMaxPrice.fromMap(Map<String, dynamic> map) {
    return CategoryMaxPrice(
      categoryName: map[DbConstants.aliasCategoryName] as String,
      productName: map[DbConstants.colProductName] as String,
      maxPrice: (map[DbConstants.aliasMaxPrice] as num).toDouble(),
    );
  }
}
