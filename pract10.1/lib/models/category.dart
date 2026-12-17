import '../constants/db_constants.dart';

class Category {
  final int? id;
  final String name;
  final String description;

  const Category({
    this.id,
    required this.name,
    required this.description,
  });

  Category copyWith({
    int? id,
    String? name,
    String? description,
  }) {
    return Category(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) DbConstants.colCategoryId: id,
      DbConstants.colCategoryName: name,
      DbConstants.colCategoryDescription: description,
    };
  }

  factory Category.fromMap(Map<String, dynamic> map) {
    return Category(
      id: map[DbConstants.colCategoryId] as int?,
      name: map[DbConstants.colCategoryName] as String,
      description: (map[DbConstants.colCategoryDescription] as String?) ?? '',
    );
  }

  @override
  String toString() =>
      'Category(id: $id, name: $name, description: $description)';
}

class CategoryWithCount {
  final Category category;
  final int productCount;

  const CategoryWithCount({
    required this.category,
    required this.productCount,
  });

  factory CategoryWithCount.fromMap(Map<String, dynamic> map) {
    return CategoryWithCount(
      category: Category.fromMap(map),
      productCount: (map[DbConstants.aliasProductCount] as num?)?.toInt() ?? 0,
    );
  }
}