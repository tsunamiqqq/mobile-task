import '../constants/db_constants.dart';

class Product {
  final int? id;
  final String name;
  final double price;
  final int stock;

  const Product({
    this.id,
    required this.name,
    required this.price,
    required this.stock,
  });

  Product copyWith({
    int? id,
    String? name,
    double? price,
    int? stock,
  }) {
    return Product(
      id: id ?? this.id,
      name: name ?? this.name,
      price: price ?? this.price,
      stock: stock ?? this.stock,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) DbConstants.colProductId: id,
      DbConstants.colProductName: name,
      DbConstants.colProductPrice: price,
      DbConstants.colProductStock: stock,
    };
  }

  factory Product.fromMap(Map<String, dynamic> map) {
    return Product(
      id: map[DbConstants.colProductId] as int?,
      name: map[DbConstants.colProductName] as String,
      price: (map[DbConstants.colProductPrice] as num).toDouble(),
      stock: (map[DbConstants.colProductStock] as num).toInt(),
    );
  }
}

class TopProduct {
  final Product product;
  final int totalSold;

  const TopProduct({
    required this.product,
    required this.totalSold,
  });

  factory TopProduct.fromMap(Map<String, dynamic> map) {
    return TopProduct(
      product: Product.fromMap(map),
      totalSold: (map[DbConstants.aliasTotalSold] as num?)?.toInt() ?? 0,
    );
  }
}
